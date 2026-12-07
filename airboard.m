% ================= AIRBOARD (red pen, accuracy fixes)final final final =================
% The tracker learns the EXACT colour of your pen tip when you box it.
% Position = correlation (coarse) + centre of the pen-coloured blob (fine).

% ---------- SETTINGS ----------
h             = fspecial('average', 5);
brush         = 1;       % pen thickness: 1 = 3x3 pixels (0 = thinnest)
penDown       = true;
lastKey       = '';
minConf       = 0.70;    % shape-match score needed near the last position
minConfRelock = 0.85;    % stricter score when searching the whole frame
minStrength   = 0.50;    % matched spot must be at least this fraction as
                         % "pen-coloured" as your template (kills faint look-alikes)
win           = 45;      % search window half-size around the last position
maxLost       = 15;      % frames to keep searching locally before giving up
follow        = 0.80;    % 1 = follow the match exactly, lower = smoother but laggy
colorTol      = 80;      % colour distance counted as "pen colour"
                         %   skin / other red things show up -> lower it (60)
                         %   pen gets lost in dim light      -> raise it (100)
showMap       = false;   % press 'm' while running to see what the tracker sees

% ---------- GET FIRST AVAILABLE FRAME ----------
while true
    frameFiles = dir('frame_*.png');
    if ~isempty(frameFiles)
        [~, idx] = sort({frameFiles.name});
        latestFile = frameFiles(idx(end)).name;
        try
            frame = imread(latestFile);
            break;
        catch
            pause(0.01);
        end
    else
        pause(0.03);
    end
end

lastFrameName = latestFile;
[H, W, ~] = size(frame);

% ---------- SELECT PEN TEMPLATE ----------
imshow(frame);
title('1) Drag a box around the pen tip, then double-click inside it');
rect = round(getrect);
rect(1) = max(rect(1), 1);   rect(2) = max(rect(2), 1);
rect(3) = min(rect(3), W - rect(1));
rect(4) = min(rect(4), H - rect(2));

hold on; rectangle('Position', rect, 'EdgeColor', 'y');
title('2) Now click the exact spot you want to draw with (the very tip)');
tipClick = round(ginput(1));
close(gcf);

tipInTpl = tipClick - [rect(1) rect(2)];   % tip position inside the box (x, y)

% ---------- LEARN THE PEN COLOUR ----------
% average colour of the most colourful 15% of pixels in the box (= the pen tip)
boxRGB = double(frame(rect(2):rect(2)+rect(4), rect(1):rect(1)+rect(3), :));
sat    = max(boxRGB, [], 3) - min(boxRGB, [], 3);
vals   = sort(sat(:), 'descend');
k      = max(round(0.15*numel(vals)), 3);
sel    = sat >= vals(k);
penRGB = zeros(1,3);
for ch = 1:3
    layer = boxRGB(:,:,ch);
    penRGB(ch) = mean(layer(sel));
end
fprintf('Learned pen colour (R G B): %d %d %d\n', ...
        round(penRGB(1)), round(penRGB(2)), round(penRGB(3)));

% colour-closeness map: bright where a pixel is close to the pen colour
mapFn = @(f) 255 * max(0, 1 - sqrt((double(f(:,:,1)) - penRGB(1)).^2 + ...
                                   (double(f(:,:,2)) - penRGB(2)).^2 + ...
                                   (double(f(:,:,3)) - penRGB(3)).^2) / colorTol);

penMap = mapFn(frame);
tpl = penMap(rect(2):rect(2)+rect(4), rect(1):rect(1)+rect(3));
smoothtpl = imfilter(tpl, h, 'replicate');
[th, tw] = size(tpl);

% centre of the pen-coloured blob inside the template, and where the tip sits
% relative to that centre (used later for sub-pixel positioning)
[gx, gy] = meshgrid(0:tw-1, 0:th-1);
tplSum  = sum(smoothtpl(:));
tplCx   = sum(sum(smoothtpl .* gx)) / tplSum;
tplCy   = sum(sum(smoothtpl .* gy)) / tplSum;
tplMean = tplSum / numel(smoothtpl);
offC    = tipInTpl - [tplCx tplCy];

% ---------- CANVAS ----------
canvas  = zeros(H, W, 3, 'uint8');
inkMask = false(H, W);

selectedColor = uint8([0 0 255]);   % default ink: blue (easy to tell from a red pen)
colorName     = 'BLUE';

eraserMode  = false;
eraserBrush = 12;

prev      = tipClick;   % search centre: last accepted pen position
lastDraw  = [];         % last point we drew from (empty = pen lifted)
lostCount = 0;

tPrev  = tic;
fpsNow = 20;

% ---------- WINDOW ----------
fig = figure('Name', 'AIRBOARD', ...
             'NumberTitle', 'off', ...
             'KeyPressFcn', @(~, e) assignin('base', 'lastKey', e.Key));
hImg = imshow(frame);

% ---------- EVERY FRAME ----------
while ishandle(fig)

    % 1. FIND THE NEWEST FRAME
    frameFiles = dir('frame_*.png');
    if isempty(frameFiles)
        pause(0.03);
        continue;
    end

    [~, idx] = sort({frameFiles.name});
    latestFile = frameFiles(idx(end)).name;

    if strcmp(latestFile, lastFrameName)
        pause(0.01);
        continue;
    end

    % 2. READ THE FRAME
    success = false;
    for attempt = 1:10
        try
            frame = imread(latestFile);
            success = true;
            break;
        catch
            pause(0.01);
        end
    end
    if ~success
        continue;
    end

    lastFrameName = latestFile;

    if size(frame,1) ~= H || size(frame,2) ~= W
        continue;
    end

    % speed readout (low fps = jagged drawing, because the pen moves far between frames)
    dt = toc(tPrev);  tPrev = tic;
    fpsNow = 0.9*fpsNow + 0.1/max(dt, 1e-3);

    % 3. CLEAN UP OLD FRAME FILES
    for j = 1:numel(frameFiles)
        if ~strcmp(frameFiles(j).name, latestFile)
            try
                delete(frameFiles(j).name);
            catch
            end
        end
    end

    % 4. PREPARE IMAGE
    smoothimg = imfilter(mapFn(frame), h, 'replicate');

    % 5. TRACK PEN (window near the last position; it grows while the pen is lost)
    winNow = min(win + 10*lostCount, 90);
    if isempty(prev)
        x1 = 1; x2 = W; y1 = 1; y2 = H;
        need = minConfRelock;
    else
        px = round(prev(1));  py = round(prev(2));
        x1 = max(px-winNow, 1);  x2 = min(px+winNow, W);
        y1 = max(py-winNow, 1);  y2 = min(py+winNow, H);
        need = minConf;
    end
    sub = smoothimg(y1:y2, x1:x2);

    peak = 0; strength = 0; tipX = 1; tipY = 1;
    if size(sub,1) >= th && size(sub,2) >= tw
        c  = normxcorr2(smoothtpl, sub);
        cv = c(th:size(sub,1), tw:size(sub,2));   % only spots where the template fully fits
        [peak, ix] = max(cv(:));
        if isnan(peak), peak = 0; end
        [r, cc] = ind2sub(size(cv), ix);          % (cc, r) = template's top-left in the window

        % the matched patch of the colour map
        box     = sub(r:r+th-1, cc:cc+tw-1);
        boxSum  = sum(box(:));
        strength = (boxSum / numel(box)) / tplMean;   % how pen-coloured it really is

        % fine position: centre of the pen-coloured blob inside the matched patch
        if boxSum > 0
            bCx = sum(sum(box .* gx)) / boxSum;
            bCy = sum(sum(box .* gy)) / boxSum;
        else
            bCx = tplCx;  bCy = tplCy;
        end
        tipX = (cc + x1 - 1) + bCx + offC(1);
        tipY = (r  + y1 - 1) + bCy + offC(2);
        tipX = min(max(tipX,1), W);
        tipY = min(max(tipY,1), H);
    end

    % 6. DRAW
    accepted = false;

    if peak > need && strength >= minStrength

        accepted  = true;
        lostCount = 0;
        tip = [tipX tipY];

        if ~isempty(prev)
            tip = follow*tip + (1-follow)*prev;
        end

        if penDown && ~isempty(lastDraw)

            n  = ceil(norm(tip - lastDraw)) + 1;
            xs = round(linspace(lastDraw(1), tip(1), n));
            ys = round(linspace(lastDraw(2), tip(2), n));

            if eraserMode
                currentBrush = eraserBrush;
            else
                currentBrush = brush;
            end

            for k = 1:n
                ya = max(ys(k)-currentBrush, 1);
                yb = min(ys(k)+currentBrush, H);
                xa = max(xs(k)-currentBrush, 1);
                xb = min(xs(k)+currentBrush, W);

                if eraserMode
                    inkMask(ya:yb, xa:xb) = false;
                else
                    inkMask(ya:yb, xa:xb) = true;
                    canvas(ya:yb, xa:xb, 1) = selectedColor(1);
                    canvas(ya:yb, xa:xb, 2) = selectedColor(2);
                    canvas(ya:yb, xa:xb, 3) = selectedColor(3);
                end
            end

        end

        lastDraw = tip;
        prev     = tip;

    else

        % pen not found this frame: lift the pen (no stray lines), but keep
        % searching near the last spot for a while before searching everywhere
        lastDraw  = [];
        lostCount = lostCount + 1;
        if lostCount >= maxLost
            prev = [];
        end

    end

    % 7. OVERLAY DRAWING ON LIVE FRAME (or show the tracker's map: press 'm')
    if showMap
        out = repmat(uint8(min(smoothimg, 255)), [1 1 3]);
    else
        out = frame;
        for channel = 1:3
            currentChannel = out(:,:,channel);
            inkChannel = canvas(:,:,channel);
            currentChannel(inkMask) = inkChannel(inkMask);
            out(:,:,channel) = currentChannel;
        end
    end

    % green tracking marker (sits on the exact tip)
    if accepted
        mx = round(tip(1));  my = round(tip(2));
        yRange = max(my-3,1):min(my+3,H);
        xRange = max(mx-3,1):min(mx+3,W);
        out(yRange, xRange, :) = ...
            repmat(reshape(uint8([0 255 0]),1,1,3), ...
            numel(yRange), numel(xRange));
    end

    % 8. DISPLAY
    set(hImg, 'CData', out);

    if eraserMode
        modeText = 'ERASER';
    elseif penDown
        modeText = 'DRAWING';
    else
        modeText = 'HOVER';
    end

    title(sprintf('AIRBOARD | %s | %s | Peak %.2f | Strength %.2f | %.0f fps', ...
          modeText, colorName, peak, strength, fpsNow));

    drawnow limitrate;

    % 9. KEYBOARD CONTROLS (click the figure window first)
    switch lastKey

        case 'c'                                  % clear board
            inkMask(:) = false;
            canvas(:)  = 0;

        case 'd'                                  % pen up / down
            penDown = ~penDown;

        case 'e'                                  % eraser on / off
            eraserMode = ~eraserMode;

        case 'm'                                  % show / hide the tracker's map
            showMap = ~showMap;

        case '1'
            selectedColor = uint8([255 0 0]);   colorName = 'RED';    eraserMode = false;

        case '2'
            selectedColor = uint8([0 0 255]);   colorName = 'BLUE';   eraserMode = false;

        case '3'
            selectedColor = uint8([0 255 0]);   colorName = 'GREEN';  eraserMode = false;

        case '4'
            selectedColor = uint8([0 0 0]);     colorName = 'BLACK';  eraserMode = false;

        case 's'                                  % save drawing
            imwrite(out, 'board.png');
            disp('Drawing saved as board.png');

        case 'q'                                  % quit
            break;

    end

    lastKey = '';

end

% ================= END AIRBOARD =================