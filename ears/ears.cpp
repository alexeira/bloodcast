#include "parakeet.h"
#include "silero.h"
#include "whisper.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <thread>
#include <vector>

#ifdef _WIN32
#define NOMINMAX
#include <windows.h>
#include <fcntl.h>
#include <io.h>
#else
#include <unistd.h>
#endif

enum Exit { DONE = 0, USAGE = 2, BAD_MODEL = 3, BAD_SOUND = 4, FAILED = 5, STOPPED = 6 };

static const int RATE = 16000;
static const size_t FRAME = RATE / 50;

[[noreturn]] static void leave(int code) {
    fflush(stdout);
    std::_Exit(code);
}

static void remove_file(const std::string & path) {
#ifdef _WIN32
    int n = MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, nullptr, 0);
    std::wstring wide(n, 0);
    MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, &wide[0], n);
    DeleteFileW(wide.c_str());
#else
    unlink(path.c_str());
#endif
}

static void stop_with_the_parent(const std::string & audio) {
    std::thread([audio] {
        char byte;
#ifdef _WIN32
        DWORD got = 0;
        ReadFile(GetStdHandle(STD_INPUT_HANDLE), &byte, 1, &got, nullptr);
#else
        ssize_t got = read(0, &byte, 1);
        (void)got;
#endif
        if (audio.find("bloodcast-voice-") != std::string::npos) remove_file(audio);
        std::_Exit(STOPPED);
    }).detach();
}

static FILE * open_file(const std::string & path) {
#ifdef _WIN32
    int n = MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, nullptr, 0);
    std::wstring wide(n, 0);
    MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, &wide[0], n);
    HANDLE file = CreateFileW(wide.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr);
    if (file == INVALID_HANDLE_VALUE) return nullptr;
    return _fdopen(_open_osfhandle(reinterpret_cast<intptr_t>(file), _O_RDONLY | _O_BINARY), "rb");
#else
    return fopen(path.c_str(), "rb");
#endif
}

static uint32_t le32(const unsigned char * p) { return p[0] | p[1] << 8 | p[2] << 16 | uint32_t(p[3]) << 24; }
static uint32_t le16(const unsigned char * p) { return p[0] | p[1] << 8; }

static bool read_sound(const std::string & path, std::vector<float> & out) {
    FILE * f = open_file(path);
    if (!f) return false;
    unsigned char head[12];
    bool formed = false, good = false;
    if (fread(head, 1, 12, f) == 12 && !memcmp(head, "RIFF", 4) && !memcmp(head + 8, "WAVE", 4)) {
        unsigned char chunk[8];
        while (fread(chunk, 1, 8, f) == 8) {
            uint32_t len = le32(chunk + 4);
            if (!memcmp(chunk, "fmt ", 4)) {
                unsigned char form[16];
                if (len < 16 || fread(form, 1, 16, f) != 16) break;
                formed = le16(form) == 1 && le16(form + 2) == 1 && le32(form + 4) == RATE && le16(form + 14) == 16;
                if (!formed || fseek(f, long(len - 16 + (len & 1)), SEEK_CUR)) break;
            } else if (!memcmp(chunk, "data", 4)) {
                if (!formed) break;
                unsigned char piece[8192];
                uint32_t left = len;
                while (left >= 2) {
                    size_t got = fread(piece, 1, std::min<uint32_t>(left & ~1u, sizeof(piece)), f);
                    if (got < 2) break;
                    for (size_t i = 0; i + 1 < got; i += 2) out.push_back(int16_t(le16(piece + i)) / 32768.0f);
                    left -= uint32_t(got);
                }
                good = left < 2;
                break;
            } else if (fseek(f, long(len + (len & 1)), SEEK_CUR)) {
                break;
            }
        }
    }
    fclose(f);
    return good;
}

/// Quiet voices lose whole phrases: every moment is scaled by the loudest sample within a second of it.
static void level(std::vector<float> & sound) {
    const float target = 0.7f, most = 200.0f;
    const size_t reach = 50;
    const size_t frames = (sound.size() + FRAME - 1) / FRAME;
    std::vector<float> peak(frames, 0.0f), gain(frames, 1.0f);
    for (size_t i = 0; i < sound.size(); i++) peak[i / FRAME] = std::max(peak[i / FRAME], std::fabs(sound[i]));
    for (size_t f = 0; f < frames; f++) {
        float loudest = 0;
        for (size_t g = f < reach ? 0 : f - reach; g < std::min(frames, f + reach + 1); g++) loudest = std::max(loudest, peak[g]);
        gain[f] = loudest > 0 ? std::min(most, target / loudest) : most;
    }
    for (size_t i = 0; i < sound.size(); i++) {
        const double at = std::max(0.0, double(i) / FRAME - 0.5);
        const size_t f = std::min(frames - 1, size_t(at));
        const size_t g = std::min(frames - 1, f + 1);
        const float blend = float(at - double(f));
        const float by = gain[f] + (gain[g] - gain[f]) * blend;
        sound[i] = std::max(-1.0f, std::min(1.0f, sound[i] * by));
    }
}

static double power_of(const std::vector<float> & sound, size_t at) {
    double power = 0;
    for (size_t i = at; i < at + FRAME; i++) power += double(sound[i]) * sound[i];
    return power / FRAME;
}

static double quiet_under(const std::vector<float> & sound) {
    std::vector<double> powers;
    for (size_t at = 0; at + FRAME <= sound.size(); at += FRAME) powers.push_back(power_of(sound, at));
    if (powers.empty()) return 0;
    std::nth_element(powers.begin(), powers.begin() + powers.size() * 9 / 10, powers.end());
    return std::max(powers[powers.size() * 9 / 10] * 0.003, 1e-7);
}

/// Where the piece that starts at `from` ends: the first pause after `least` seconds, or else the quietest moment
/// near `most`.
static size_t cut_at_pause(const std::vector<float> & sound, size_t from, double quiet, double least, double most) {
    const size_t pause = RATE * 2 / 5;
    const size_t end = std::min(sound.size(), from + size_t(most * RATE));
    size_t run = 0, best = end;
    double quietest = 1e30;
    bool spoke = false;
    for (size_t at = from; at + FRAME <= end; at += FRAME) {
        const double power = power_of(sound, at);
        if (power >= quiet) {
            if (spoke && run >= pause && at - run / 2 - from >= size_t(least * RATE)) return at - run / 2;
            spoke = true;
            run = 0;
        } else {
            run += FRAME;
        }
        if (at >= from + size_t(most * RATE * 2 / 3) && power < quietest) {
            quietest = power;
            best = at + FRAME / 2;
        }
    }
    return end == sound.size() ? end : best;
}

struct Word {
    int64_t t0, t1;
    std::string text;
};

static std::string quoted(const std::string & s) {
    std::string out = "\"";
    for (size_t i = 0; i < s.size();) {
        unsigned char c = s[i];
        size_t n = c < 0x80 ? 1 : c >= 0xc2 && c < 0xe0 ? 2 : c >= 0xe0 && c < 0xf0 ? 3 : c >= 0xf0 && c < 0xf5 ? 4 : 0;
        bool whole = n > 0 && i + n <= s.size();
        for (size_t k = 1; whole && k < n; k++) whole = (static_cast<unsigned char>(s[i + k]) & 0xc0) == 0x80;
        if (whole && n == 3) {
            unsigned char d = s[i + 1];
            whole = !(c == 0xe0 && d < 0xa0) && !(c == 0xed && d >= 0xa0);
        }
        if (whole && n == 4) {
            unsigned char d = s[i + 1];
            whole = !(c == 0xf0 && d < 0x90) && !(c == 0xf4 && d >= 0x90);
        }
        if (!whole) {
            out += "\xef\xbf\xbd";
            i++;
            continue;
        }
        if (c == '"' || c == '\\') out += '\\';
        if (c < 0x20 || c == 0x7f) out += ' ';
        else out.append(s, i, n);
        i += n;
    }
    return out + "\"";
}

static bool only_marks(const std::string & s) {
    for (size_t i = 0; i < s.size(); i++) {
        const unsigned char c = s[i];
        const unsigned char d = i + 1 < s.size() ? s[i + 1] : 0;
        if (c < 0x80) {
            if (isalnum(c)) return false;
        } else if (c == 0xc2) {
            i += 1;
        } else if (c == 0xe2 && (d == 0x80 || d == 0x99)) {
            i += 2;
        } else {
            return false;
        }
    }
    return true;
}

/// Punctuation is often timed in the silence after a word, so it does not move the end of it.
static void add_token(std::vector<Word> & words, const std::string & text, int64_t t0, int64_t t1) {
    if (text.empty()) return;
    bool starts = words.empty() || text[0] == ' ';
    std::string body = text[0] == ' ' ? text.substr(1) : text;
    if (starts) {
        words.push_back({t0, std::max(t0, t1), body});
    } else {
        words.back().text += body;
        if (!only_marks(body)) words.back().t1 = std::max(words.back().t1, t1);
    }
}

/// The times are centiseconds. What is printed starts in order and does not overlap.
struct Teller {
    int64_t reached = 0;
    std::vector<Word> held;

    void tell(std::vector<Word> & words, int64_t from, int64_t to) {
        for (Word & w : words) {
            if (only_marks(w.text)) continue;
            w.t0 = std::max(reached, std::min(to, std::max(from, w.t0)));
            w.t1 = std::max(w.t0, std::min(to, w.t1));
            reached = w.t0;
            if (!held.empty()) {
                held[0].t1 = std::min(held[0].t1, w.t0);
                print(held[0]);
                held.clear();
            }
            held.push_back(w);
        }
    }

    void end() {
        if (!held.empty()) print(held[0]);
        held.clear();
    }

    static void print(const Word & w) {
        printf("{\"start\":%.2f,\"end\":%.2f,\"text\":%s}\n", w.t0 / 100.0, w.t1 / 100.0, quoted(w.text).c_str());
    }
};

static void say_progress(double done) {
    printf("{\"progress\":%.3f}\n", done);
    fflush(stdout);
}

/// Over tones and noise Whisper writes words that nobody said, so only what Silero calls a voice is transcribed.
struct Voice {
    size_t from, to;
};

struct Embedded {
    size_t at = 0;
};

static size_t read_embedded(void * context, void * out, size_t size) {
    Embedded * e = static_cast<Embedded *>(context);
    const size_t got = std::min(size, sizeof(SILERO) - e->at);
    memcpy(out, SILERO + e->at, got);
    e->at += got;
    return got;
}

static bool embedded_ends(void * context) { return static_cast<Embedded *>(context)->at >= sizeof(SILERO); }
static void close_embedded(void *) {}

/// One thread: its graphs are tiny, and more of them only wait for each other, five times as long.
static bool find_voices(const std::vector<float> & sound, std::vector<Voice> & voices) {
    Embedded embedded;
    whisper_model_loader loader = {&embedded, read_embedded, embedded_ends, close_embedded};
    whisper_vad_context_params how = whisper_vad_default_context_params();
    how.n_threads = 1;
    whisper_vad_context * vad = whisper_vad_init_with_params(&loader, how);
    if (!vad) return false;
    whisper_vad_segments * found = whisper_vad_segments_from_samples(vad, whisper_vad_default_params(), sound.data(), int(sound.size()));
    if (!found) return false;
    for (int i = 0; i < whisper_vad_segments_n_segments(found); i++) {
        const size_t from = size_t(whisper_vad_segments_get_segment_t0(found, i) * (RATE / 100));
        const size_t to = size_t(whisper_vad_segments_get_segment_t1(found, i) * (RATE / 100));
        voices.push_back({std::min(from, sound.size()), std::min(to, sound.size())});
    }
    whisper_vad_free_segments(found);
    whisper_vad_free(vad);
    return true;
}

/// Narrows a piece to what is said in it, with some room around. False when nothing is.
static bool narrow_to_voice(const std::vector<Voice> & voices, size_t & from, size_t & to) {
    const size_t room = RATE * 3 / 10, least = RATE / 4;
    size_t first = to, last = from, said = 0;
    for (const Voice & v : voices) {
        const size_t a = std::max(v.from, from), b = std::min(v.to, to);
        if (b <= a) continue;
        said += b - a;
        first = std::min(first, a);
        last = std::max(last, b);
    }
    if (said < least) return false;
    from = first > from + room ? first - room : from;
    to = std::min(to, last + room);
    return true;
}

/// Calls `hear` for each piece of the sound that has a voice in it.
template <typename Hear>
static int by_pieces(const std::vector<float> & sound, const std::vector<Voice> & voices, double least, double most, Hear hear) {
    const double quiet_power = quiet_under(sound);
    for (size_t from = 0; from < sound.size();) {
        const size_t to = cut_at_pause(sound, from, quiet_power, least, most);
        size_t start = from, end = to;
        if (narrow_to_voice(voices, start, end)) {
            const int code = hear(start, end);
            if (code != DONE) return code;
        }
        from = to;
        say_progress(double(from) / double(sound.size()));
    }
    return DONE;
}

struct Model {
    bool parakeet = false;
    whisper_alignment_heads_preset heads = WHISPER_AHEADS_NONE;
};

static bool look_at_model(const std::string & path, Model & model) {
    FILE * f = open_file(path);
    if (!f) return false;
    unsigned char head[44];
    const size_t got = fread(head, 1, sizeof(head), f);
    fclose(f);
    if (got != sizeof(head) || le32(head) != GGML_FILE_MAGIC) return false;
    const uint32_t vocabulary = le32(head + 4), audio_state = le32(head + 12), text_layers = le32(head + 36);
    model.parakeet = vocabulary < 50000;
    const bool english = vocabulary == 51864;
    if (audio_state == 384) model.heads = english ? WHISPER_AHEADS_TINY_EN : WHISPER_AHEADS_TINY;
    else if (audio_state == 512) model.heads = english ? WHISPER_AHEADS_BASE_EN : WHISPER_AHEADS_BASE;
    else if (audio_state == 768) model.heads = english ? WHISPER_AHEADS_SMALL_EN : WHISPER_AHEADS_SMALL;
    else if (audio_state == 1280 && text_layers == 4) model.heads = WHISPER_AHEADS_LARGE_V3_TURBO;
    return true;
}

/// Whisper places the start of a word in the pause before it, or on the tail of the word before: the sound of a
/// word starts after a pause that lies within its first 0.3 s. Times are centiseconds.
static int64_t after_the_pause(const std::vector<float> & sound, double quiet, int64_t from, int64_t to) {
    int64_t start = from, run = 0;
    for (int64_t at = from; at + 2 < to; at += 2) {
        const size_t sample = size_t(at) * (RATE / 100);
        if (sample + FRAME <= sound.size() && power_of(sound, sample) < quiet) {
            run += 2;
            if (run >= 8 || at + 2 - run == start) start = at + 2;
        } else if (at >= from + 30) {
            break;
        } else {
            run = 0;
        }
    }
    return start;
}

/// In shorter pieces, or with its own timestamps, Whisper skips whole sentences. The first piece with words settles
/// the language, so a later one cannot drift into another.
static int hear_with_whisper(const std::string & path, const Model & model, const std::vector<float> & sound,
                             const std::vector<Voice> & voices, std::string language, int threads) {
    const bool dtw = model.heads != WHISPER_AHEADS_NONE;
    whisper_context_params cp = whisper_context_default_params();
    cp.flash_attn = !dtw;
    cp.dtw_token_timestamps = dtw;
    cp.dtw_aheads_preset = model.heads;
    whisper_context * ctx = whisper_init_from_file_with_params(path.c_str(), cp);
    if (!ctx) return BAD_MODEL;
    if (!whisper_is_multilingual(ctx)) language = "en";
    Teller teller;
    const double quiet_power = quiet_under(sound);
    const int code = by_pieces(sound, voices, 20, 29.5, [&](size_t from, size_t to) {
        whisper_full_params p = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
        p.n_threads = threads;
        p.language = language.c_str();
        p.no_context = true;
        p.token_timestamps = true;
        p.suppress_nst = true;
        p.no_timestamps = dtw;
        p.single_segment = dtw;
        p.print_progress = false;
        p.print_realtime = false;
        p.print_timestamps = false;
        if (whisper_full(ctx, p, sound.data() + from, int(to - from)) != 0) return int(FAILED);
        std::vector<Word> words;
        const int64_t offset = int64_t(from) * 100 / RATE;
        const int64_t last = int64_t(to) * 100 / RATE;
        for (int s = 0; s < whisper_full_n_segments(ctx); s++) {
            std::vector<Word> segment;
            for (int k = 0; k < whisper_full_n_tokens(ctx, s); k++) {
                whisper_token_data d = whisper_full_get_token_data(ctx, s, k);
                if (d.id >= whisper_token_eot(ctx)) continue;
                int64_t t0 = dtw ? whisper_full_get_token_dtw_t0(ctx, s, k) : -1;
                int64_t t1 = dtw ? whisper_full_get_token_dtw_t1(ctx, s, k) : -1;
                if (t0 < 0) t0 = d.t0;
                if (t1 < 0) t1 = d.t1;
                add_token(segment, whisper_full_get_token_text(ctx, s, k), offset + t0, offset + t1);
            }
            words.insert(words.end(), segment.begin(), segment.end());
        }
        if (language == "auto" && !words.empty()) language = whisper_lang_str(whisper_full_lang_id(ctx));
        for (Word & w : words) w.t0 = after_the_pause(sound, quiet_power, std::max(w.t0, offset), std::min(w.t1, last));
        teller.tell(words, offset, last);
        return int(DONE);
    });
    if (code != DONE) return code;
    teller.end();
    printf("{\"done\":true,\"language\":%s}\n", quoted(language == "auto" ? "" : language).c_str());
    return DONE;
}

/// Parakeet drops whole sentences in long pieces.
static int hear_with_parakeet(const std::string & path, const std::vector<float> & sound, const std::vector<Voice> & voices,
                              int threads) {
    parakeet_context * ctx = parakeet_init_from_file_with_params(path.c_str(), parakeet_context_default_params());
    if (!ctx) return BAD_MODEL;
    Teller teller;
    const int code = by_pieces(sound, voices, 4, 30, [&](size_t from, size_t to) {
        parakeet_full_params p = parakeet_full_default_params(PARAKEET_SAMPLING_GREEDY);
        p.n_threads = threads;
        p.no_context = true;
        if (parakeet_full(ctx, p, sound.data() + from, int(to - from)) != 0) return int(FAILED);
        std::vector<Word> words;
        const int64_t offset = int64_t(from) * 100 / RATE;
        const int64_t last = int64_t(to) * 100 / RATE;
        for (int s = 0; s < parakeet_full_n_segments(ctx); s++) {
            for (int k = 0; k < parakeet_full_n_tokens(ctx, s); k++) {
                parakeet_token_data d = parakeet_full_get_token_data(ctx, s, k);
                const char * piece = parakeet_token_to_str(ctx, d.id);
                if (!piece) continue;
                char text[256];
                parakeet_token_to_text(piece, false, text, sizeof(text));
                add_token(words, text, offset + d.t0, offset + d.t1);
            }
        }
        teller.tell(words, offset, last);
        return int(DONE);
    });
    if (code != DONE) return code;
    teller.end();
    printf("{\"done\":true,\"language\":\"\"}\n");
    return DONE;
}

static void quiet(ggml_log_level, const char *, void *) {}

static int hear(const std::vector<std::string> & args) {
    std::string model_path, audio, language, engine;
    for (size_t i = 0; i + 1 < args.size(); i += 2) {
        const std::string & a = args[i];
        const std::string & v = args[i + 1];
        if (a == "--model") model_path = v;
        else if (a == "--audio") audio = v;
        else if (a == "--language") language = v;
        else if (a == "--engine") engine = v;
        else return USAGE;
    }
    if (args.size() % 2 || model_path.empty() || audio.empty()) return USAGE;
    if (language != "auto" && whisper_lang_id(language.c_str()) < 0) return USAGE;
    if (!engine.empty() && engine != "whisper" && engine != "parakeet") return USAGE;
    stop_with_the_parent(audio);
    Model model;
    if (!look_at_model(model_path, model) || (!engine.empty() && model.parakeet != (engine == "parakeet"))) return BAD_MODEL;
    std::vector<float> sound;
    if (!read_sound(audio, sound)) return BAD_SOUND;
    whisper_log_set(quiet, nullptr);
    parakeet_log_set(quiet, nullptr);
    ggml_log_set(quiet, nullptr);
    say_progress(0);
    level(sound);
    const int threads = std::max(1, std::min(8, int(std::thread::hardware_concurrency()) / 2));
    std::vector<Voice> voices;
    if (!find_voices(sound, voices)) return FAILED;
    if (model.parakeet) return hear_with_parakeet(model_path, sound, voices, threads);
    return hear_with_whisper(model_path, model, sound, voices, language, threads);
}

#ifdef _WIN32
int wmain(int argc, wchar_t ** argv) {
    std::vector<std::string> args;
    for (int i = 1; i < argc; i++) {
        int n = WideCharToMultiByte(CP_UTF8, 0, argv[i], -1, nullptr, 0, nullptr, nullptr);
        std::string utf8(n, 0);
        WideCharToMultiByte(CP_UTF8, 0, argv[i], -1, &utf8[0], n, nullptr, nullptr);
        utf8.resize(strlen(utf8.c_str()));
        args.push_back(utf8);
    }
    leave(hear(args));
}
#else
int main(int argc, char ** argv) { leave(hear(std::vector<std::string>(argv + 1, argv + argc))); }
#endif
