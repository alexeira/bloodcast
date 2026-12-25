#!/bin/sh
video=${1:?usage: count-frames.sh test.mp4}
ffmpeg -v error -i "$video" -vf "format=gray,crop=960:2:0:272" -fps_mode passthrough -enc_time_base 1:10000000 -f rawvideo - |
  xxd -p -c 1920 |
  awk '{ n = 0; for (b = 0; b < 16; b++) n = n * 2 + (substr($0, (102 + b * 50) * 2 + 1, 1) ~ /[89a-f]/)
         if (NR > 1) steps[n - previous]++
         previous = n }
       END { print "frames", NR; for (step in steps) print "step", step, "seen", steps[step], "times" }'
