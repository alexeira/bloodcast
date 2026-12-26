#include "parakeet.h"
#include "whisper.h"

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <thread>
#include <vector>

#ifdef _WIN32
#include <windows.h>
#else
#include <unistd.h>
#endif

enum Exit { DONE = 0, USAGE = 2, BAD_MODEL = 3, BAD_SOUND = 4, FAILED = 5, STOPPED = 6 };

static const int RATE = 16000;

[[noreturn]] static void leave(int code) {
    fflush(stdout);
    std::_Exit(code);
}

static void stop_with_the_parent() {
    std::thread([] {
        char byte;
#ifdef _WIN32
        DWORD got = 0;
        ReadFile(GetStdHandle(STD_INPUT_HANDLE), &byte, 1, &got, nullptr);
#else
        ssize_t got = read(0, &byte, 1);
        (void)got;
#endif
        std::_Exit(STOPPED);
    }).detach();
}

static FILE * open_file(const std::string & path) {
#ifdef _WIN32
    int n = MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, nullptr, 0);
    std::wstring wide(n, 0);
    MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, &wide[0], n);
    return _wfopen(wide.c_str(), L"rb");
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
        if (c < 0x20) out += ' ';
        else out.append(s, i, n);
        i += n;
    }
    return out + "\"";
}

static void say_words(const std::vector<Word> & words) {
    for (const Word & w : words) {
        printf("{\"start\":%.2f,\"end\":%.2f,\"text\":%s}\n", w.t0 / 100.0, w.t1 / 100.0, quoted(w.text).c_str());
    }
}

static void say_progress(double done) {
    printf("{\"progress\":%.2f}\n", done);
    fflush(stdout);
}

static bool only_marks(const std::string & s) {
    for (unsigned char c : s) {
        if (c >= 0x80 ? c != 0xc2 && c != 0xbf && c != 0xa1 && c != 0xe2 && c != 0x80 : isalnum(c)) return false;
    }
    return true;
}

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

static void whisper_progress(whisper_context *, whisper_state *, int percent, void *) { say_progress(percent / 100.0); }

static int hear_with_whisper(const std::string & model, const std::vector<float> & sound, const std::string & language,
                             int threads, bool gpu, bool dtw) {
    whisper_context_params cp = whisper_context_default_params();
    cp.use_gpu = gpu;
    cp.flash_attn = !dtw;
    cp.dtw_token_timestamps = dtw;
    cp.dtw_aheads_preset = model.find("large-v3-turbo") != std::string::npos ? WHISPER_AHEADS_LARGE_V3_TURBO
                                                                            : WHISPER_AHEADS_SMALL;
    whisper_context * ctx = whisper_init_from_file_with_params(model.c_str(), cp);
    if (!ctx) return BAD_MODEL;
    whisper_full_params p = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
    p.n_threads = threads;
    p.language = language.c_str();
    p.token_timestamps = true;
    p.suppress_nst = true;
    p.print_progress = false;
    p.print_realtime = false;
    p.print_timestamps = false;
    p.progress_callback = whisper_progress;
    if (whisper_full(ctx, p, sound.data(), int(sound.size())) != 0) return FAILED;
    std::vector<Word> words;
    for (int s = 0; s < whisper_full_n_segments(ctx); s++) {
        std::vector<Word> segment;
        for (int k = 0; k < whisper_full_n_tokens(ctx, s); k++) {
            whisper_token_data d = whisper_full_get_token_data(ctx, s, k);
            if (d.id >= whisper_token_eot(ctx)) continue;
            int64_t t0 = dtw ? whisper_full_get_token_dtw_t0(ctx, s, k) : -1;
            int64_t t1 = dtw ? whisper_full_get_token_dtw_t1(ctx, s, k) : -1;
            if (t0 < 0) t0 = d.t0;
            if (t1 < 0) t1 = d.t1;
            add_token(segment, whisper_full_get_token_text(ctx, s, k), t0, t1);
        }
        words.insert(words.end(), segment.begin(), segment.end());
    }
    say_words(words);
    printf("{\"done\":true,\"language\":%s}\n", quoted(whisper_lang_str(whisper_full_lang_id(ctx))).c_str());
    return DONE;
}

static size_t cut_at_pause(const std::vector<float> & sound, size_t from, double quiet, double pause, double least, double most) {
    const size_t window = RATE / 50;
    const size_t end = std::min(sound.size(), from + size_t(most * RATE));
    size_t run = 0, best = end;
    double quietest = 1e30;
    bool spoke = false;
    for (size_t at = from; at + window <= end; at += window) {
        double power = 0;
        for (size_t i = at; i < at + window; i++) power += double(sound[i]) * sound[i];
        power /= window;
        if (power >= quiet) {
            if (spoke && run >= size_t(pause * RATE) && at - run / 2 - from >= size_t(least * RATE)) return at - run / 2;
            spoke = true;
            run = 0;
        } else {
            run += window;
        }
        if (at >= from + size_t(most * RATE * 2 / 3) && power < quietest) {
            quietest = power;
            best = at + window / 2;
        }
    }
    return end == sound.size() ? end : best;
}

static double quiet_under(const std::vector<float> & sound) {
    const size_t window = RATE / 50;
    std::vector<double> powers;
    for (size_t at = 0; at + window <= sound.size(); at += window) {
        double power = 0;
        for (size_t i = at; i < at + window; i++) power += double(sound[i]) * sound[i];
        powers.push_back(power / window);
    }
    if (powers.empty()) return 0;
    std::nth_element(powers.begin(), powers.begin() + powers.size() * 9 / 10, powers.end());
    return std::max(powers[powers.size() * 9 / 10] * 0.003, 1e-7);
}

static int hear_with_parakeet(const std::string & model, const std::vector<float> & sound, int threads, bool gpu) {
    parakeet_context_params cp = parakeet_context_default_params();
    cp.use_gpu = gpu;
    parakeet_context * ctx = parakeet_init_from_file_with_params(model.c_str(), cp);
    if (!ctx) return BAD_MODEL;
    const double quiet_power = quiet_under(sound);
    for (size_t from = 0; from < sound.size();) {
        size_t to = cut_at_pause(sound, from, quiet_power, 0.4, 4, 30);
        parakeet_full_params p = parakeet_full_default_params(PARAKEET_SAMPLING_GREEDY);
        p.n_threads = threads;
        p.no_context = true;
        if (parakeet_full(ctx, p, sound.data() + from, int(to - from)) != 0) return FAILED;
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
                add_token(words, text, std::min(offset + d.t0, last), std::min(offset + d.t1, last));
            }
        }
        say_words(words);
        from = to;
        say_progress(double(from) / double(sound.size()));
    }
    printf("{\"done\":true,\"language\":\"\"}\n");
    return DONE;
}

static void quiet(ggml_log_level, const char *, void *) {}

static int hear(const std::vector<std::string> & args) {
    std::string model, audio, language, engine = "parakeet", times = "dtw";
    int threads = std::max(1, std::min(8, int(std::thread::hardware_concurrency()) / 2));
    bool gpu = true;
    for (size_t i = 0; i < args.size(); i++) {
        const std::string & a = args[i];
        if (a == "--cpu") {
            gpu = false;
            continue;
        }
        if (i + 1 >= args.size()) return USAGE;
        const std::string & v = args[++i];
        if (a == "--model") model = v;
        else if (a == "--audio") audio = v;
        else if (a == "--language") language = v;
        else if (a == "--threads") threads = std::max(1, std::min(64, atoi(v.c_str())));
        else if (a == "--engine") engine = v;
        else if (a == "--times") times = v;
        else return USAGE;
    }
    if (model.empty() || audio.empty() || (language != "auto" && language != "es" && language != "en")) return USAGE;
    std::vector<float> sound;
    if (!read_sound(audio, sound)) return BAD_SOUND;
    whisper_log_set(quiet, nullptr);
    parakeet_log_set(quiet, nullptr);
    ggml_log_set(quiet, nullptr);
    stop_with_the_parent();
    say_progress(0);
    if (engine == "whisper") return hear_with_whisper(model, sound, language, threads, gpu, times == "dtw");
    return hear_with_parakeet(model, sound, threads, gpu);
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
