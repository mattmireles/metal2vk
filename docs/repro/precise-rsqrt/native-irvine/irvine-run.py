import fcntl, os, subprocess, sys, time
fd = os.open("/tmp/qween-gpu.lock", os.O_RDWR)  # existing inode; never create or replace
t = time.time(); fcntl.lockf(fd, fcntl.LOCK_EX)  # blocks while another lane holds it
print("lock acquired after %.1fs" % (time.time() - t), flush=True)
env = dict(os.environ, DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer", SDKROOT="/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX26.2.sdk",
           NATIVE_BENCH_BIN=os.path.expanduser("~/.local/share/qween-p124/out/native-bench"))
os.chdir(os.path.expanduser("~/.local/share/qween-p124"))
r = subprocess.run(["bash", "bench/native-metal/run.sh", "--rsqrt", "cases/precise_rsqrt/rsqrt_precise.metal",
                    "out/in.padded.u32le.bin", "out/native"], env=env)
print("run.sh exit code:", r.returncode, flush=True)
fcntl.lockf(fd, fcntl.LOCK_UN); os.close(fd)
sys.exit(r.returncode)
