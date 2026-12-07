import cv2
import os
import time
import glob

os.chdir(os.path.dirname(os.path.abspath(__file__)))
print("Saving into:", os.getcwd())

# Wipe leftovers from earlier runs, so MATLAB never mistakes an old file
# for the "newest" one.
for f in glob.glob("frame_*.png") + glob.glob("temp_*.png"):
    try:
        os.remove(f)
    except OSError:
        pass

cap = cv2.VideoCapture(0, cv2.CAP_DSHOW)
cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)

try:
    while True:
        cap.grab()                    # throw away a possibly stale buffered photo
        ok, frame = cap.read()        # this one is fresh

        if not ok:
            print("Camera gave no frame")
            break

        frame = cv2.flip(frame, 1)
        frame = cv2.resize(frame, (320, 240))

        stamp = time.time_ns()        # always increasing, even after a restart
        filename = f"frame_{stamp}.png"
        tempname = f"temp_{stamp}.png"

        # compression level 1 = fast to save (the default is slow)
        cv2.imwrite(tempname, frame, [cv2.IMWRITE_PNG_COMPRESSION, 1])
        os.replace(tempname, filename)

finally:
    cap.release()