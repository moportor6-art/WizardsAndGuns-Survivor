# 0.11: sonidos de la esquiva del original (Player/Dash Roll Comp) -> assets/audio/esquiva_N.ogg
import subprocess, sys, os
SRC = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/wag/audio/Player"
for i in range(1, 5):
    f = os.path.join(SRC, "Dash Roll Comp - %02d.ogg" % i)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-ac", "1", "-ar", "32000", "-c:a", "libvorbis", "-q:a", "2", "assets/audio/esquiva_%d.ogg" % i], check=True)
print("esquiva: 4")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", os.path.join(SRC, "TeleportBegin.ogg"), "-ac", "1", "-ar", "32000", "-c:a", "libvorbis", "-q:a", "2", "assets/audio/teletransporte.ogg"], check=True)
