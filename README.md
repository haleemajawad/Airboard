# AirBoard 🎨
### A Contactless Air-Drawing Whiteboard Using Digital Image Processing

AirBoard is a contactless drawing system that allows users to draw in the air using a coloured pen and an ordinary webcam. It tracks the movement of the pen in real time and converts it into digital strokes on a virtual canvas.

Developed as a **Digital Image Processing course project** at COMSATS University Islamabad, Lahore Campus.

---

## Project Overview

Traditional interactive whiteboards require touchscreens or specialised hardware. AirBoard explores a simpler alternative by using a webcam and image processing techniques to track a coloured pen without requiring physical contact with a screen.

The project combines Python for webcam frame capture with MATLAB for image processing and pen tracking.

## How It Works

The system follows these steps:

1. **Webcam Capture:** A Python script captures webcam frames at 320 × 240 resolution, mirrors them and saves them for MATLAB to process.
2. **Pen Selection:** The user selects the pen tip by drawing a bounding box around it and clicking the exact drawing point.
3. **Colour Detection:** The program learns the selected pen's colour and creates a colour map that highlights matching pixels.
4. **Noise Reduction:** A 5 × 5 averaging filter smooths the colour map and reduces unwanted noise.
5. **Template Matching:** MATLAB uses normalized cross-correlation (`normxcorr2`) to locate the pen within a limited search region around its previous position.
6. **Position Refinement:** The centre of the detected pen-coloured region helps refine the drawing position.
7. **Drawing:** Consecutive pen positions are connected to create continuous strokes on a separate digital canvas, which is overlaid on the live webcam feed.

## Technologies Used

| Technology | Purpose |
|---|---|
| MATLAB R2018a | Image processing and pen tracking |
| Python | Webcam frame capture |
| OpenCV | Camera access and frame handling |
| MATLAB Image Processing Toolbox | Filtering, correlation and image operations |

## Digital Image Processing Concepts

This project applies several concepts covered in the Digital Image Processing course:

- **Convolution:** Applying filters to image data.
- **Spatial Filtering:** Using a 5 × 5 averaging filter to reduce noise.
- **Colour-Based Segmentation:** Identifying pixels matching the selected pen colour.
- **Template Matching:** Finding the pen using a reference template.
- **Normalized Cross-Correlation:** Measuring similarity between the template and regions of the image.
- **Image Overlay:** Combining the live webcam feed with the drawing canvas.

## Features

- Contactless air drawing using a coloured pen.
- Live pen tracking through an ordinary webcam.
- Four selectable ink colours.
- Eraser functionality.
- Clear canvas and save drawing as an image.
- Pen up/down controls to separate strokes.
- Live tracking map to visualise what the tracking algorithm detects.
- Correlation score and frame-rate display.

## Problems Encountered and Solutions

Building AirBoard involved several challenges:

**1. MATLAB Webcam Compatibility**

MATLAB R2018a did not provide the webcam support needed for this setup. Python and OpenCV were used to capture webcam frames, which MATLAB then processed.

**2. Processing Lag**

Large frames and unnecessary camera buffering caused delays. This was addressed by reducing frame resolution, limiting the tracking search area, flushing the camera buffer and managing old frame files.

**3. False Pen Detection**

Objects with similar colours, such as skin, glasses and background elements, sometimes caused incorrect detections. Learning the selected pen's specific colour and checking detection strength helped reduce these errors.

**4. Random Tracking Jumps**

The tracker occasionally detected incorrect positions. A limited search window, correlation checks and rejecting unreliable detections helped reduce random jumps and stray lines.

**5. Inaccurate Drawing Position**

The detected position did not always match the actual pen tip. Selecting the exact tip during calibration, storing its offset and refining the detected position improved drawing accuracy.

## Limitations

- Tracking performance can decrease with significant lighting changes.
- Large changes in pen rotation can affect detection.
- Low webcam frame rates can affect drawing smoothness.
- The system currently relies on manual pen selection and pen up/down controls.

## Future Improvements

- Adaptive template updating for more reliable tracking.
- Higher-resolution webcam capture.
- Automatic pen up/down detection using pen pose.
- Improved tracking under changing lighting conditions.
- Further optimisation for smoother real-time performance.

## Running the Project

### Prerequisites

- Windows
- MATLAB R2018a
- MATLAB Image Processing Toolbox
- Python 3
- OpenCV (`opencv-python`)
- A working webcam
- A coloured pen (red was used for testing)

### Setup

**1. Clone the repository**

```bash
git clone YOUR_REPOSITORY_URL
```

**2. Install Python dependency**

```bash
pip install opencv-python
```

**3. Start webcam capture**

Run the Python webcam capture script:

```bash
python camera.py
```

**4. Open MATLAB**

Open the MATLAB project folder and run the main AirBoard script.

**5. Calibrate the pen**

- Place the coloured pen in front of the webcam.
- Select the pen tip using the calibration interface.
- Start drawing in the air!

*Note: Ensure the Python frame capture script and MATLAB processing script use the correct shared frame directory.*

---

## Project Information

**Project:** AirBoard: A Contactless Air-Drawing Whiteboard Using Digital Image Processing

**Developer:** Haleema Jawad

**University:** COMSATS University Islamabad, Lahore Campus

**Course:** Digital Image Processing

---

Made with curiosity, lots of debugging, and a little patience with MATLAB. :)
