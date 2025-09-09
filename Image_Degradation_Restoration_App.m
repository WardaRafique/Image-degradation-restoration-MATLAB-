function Image_Degradation_Restoration_App  

    % Global Variables 
    global imgOriginal imgNoisy imgRecovered
    imgOriginal = [];
    imgNoisy = [];
    imgRecovered = [];

    % Color scheme
    bgColor = [0.95 0.95 1];
    btnColor = [0.2 0.4 0.6];
    psnrBtnColor = [0.2 0.6 0.4]; 
    textColor = [1 1 1];

    % Create the main figure window
    fig = uifigure('Name','Image Degradation and Restoration Application',...
                   'Position',[100 100 1000 650],...
                   'Color', bgColor);

    % Main Title
    uilabel(fig,'Text','Image Degradation and Restoration Application',...
        'Position',[250 590 450 30],'FontSize',18,'FontWeight','bold');

    % Create axes
    axOriginal = uiaxes(fig,'Position',[50 330 200 200]);
    title(axOriginal, 'Original Image');

    axNoisy = uiaxes(fig,'Position',[270 330 200 200]);
    title(axNoisy, 'Noisy / Blurred Image');

    axRecovered = uiaxes(fig,'Position',[490 330 200 200]);
    title(axRecovered, 'Recovered Image');

    axHistOriginal = uiaxes(fig,'Position',[50 70 200 200]);
    title(axHistOriginal, 'Histogram: Original');

    axHistNoisy = uiaxes(fig,'Position',[270 70 200 200]);
    title(axHistNoisy, 'Histogram: Noisy / Blurred');

    axHistRecovered = uiaxes(fig,'Position',[490 70 200 200]);
    title(axHistRecovered, 'Histogram: Recovered');

    % Custom button style function
    function btn = styledButton(parent, label, yPos, callback, color)
        btn = uibutton(parent,'Text',label,...
            'Position',[750 yPos 180 35],...
            'BackgroundColor',color,...
            'FontWeight','bold',...
            'FontColor',textColor,...
            'ButtonPushedFcn', callback);
    end

    % Buttons
    styledButton(fig, 'Browse Image', 490, @(btn,event) browseImage(), btnColor);
    
    ddNoise = uidropdown(fig,'Position',[750 440 180 30],...
        'Items',{'Select Noise','Gaussian','Rayleigh','Exponential','Erlang','Impulse','Uniform'},...
        'Value','Select Noise', ...
        'FontWeight','bold',...
        'BackgroundColor',[0.85 0.9 1],...
        'ValueChangedFcn', @(dd,event) addNoise(dd.Value));

    styledButton(fig, 'Apply Blur', 390, @(btn,event) applyBlur(), btnColor);
    styledButton(fig, 'Recover Image', 340, @(btn,event) recoverImage(), btnColor);
    styledButton(fig, 'PSNR: Original', 290, @(btn,event) checkPSNROriginal(), psnrBtnColor);
    styledButton(fig, 'PSNR: Restored', 240, @(btn,event) checkPSNRRecovered(), psnrBtnColor);

    % Browse image
    function browseImage()
        warning('off','images:initSize:adjustingMag');
        [file, path] = uigetfile({'*.jpg;*.png;*.bmp', 'Image Files'});
        if isequal(file, 0)
            return;
        end
        fullFilePath = fullfile(path, file);
        imgOriginal = imread(fullFilePath);
        if size(imgOriginal,3)==1
            imgOriginal = repmat(imgOriginal,1,1,3); 
        end
        imshow(imgOriginal, 'Parent', axOriginal);
        updateHistogram(axHistOriginal, imgOriginal);
        imgNoisy = [];
        imgRecovered = [];
        cla(axNoisy); cla(axRecovered);
        cla(axHistNoisy); cla(axHistRecovered);
    end

    % Noise function 
    function addNoise(noiseType)
        if isempty(imgOriginal)
            uialert(fig,'Please browse an image first.','Error');
            return;
        end
        if strcmp(noiseType, 'Select Noise')
            return;
        end

        imgNoisy = im2double(imgOriginal);    
        for c = 1:3
            imgNoisy(:,:,c) = addNoiseToChannel(imgNoisy(:,:,c), noiseType);
        end
        imgNoisy = im2uint8(imgNoisy);
        imshow(imgNoisy, 'Parent', axNoisy);              
        updateHistogram(axHistNoisy, imgNoisy);
    end
           
    function noisyChannel = addNoiseToChannel(channel, noiseType)
        switch lower(noiseType)
            case 'gaussian'
                noisyChannel = imnoise(channel, 'gaussian', 0, 0.01);
            case 'rayleigh'
                rayleighNoise = sqrt(-2*0.01*log(1 - rand(size(channel))));
                noisyChannel = channel + rayleighNoise;
            case 'exponential'
                expNoise = -0.05*log(rand(size(channel)));
                noisyChannel = channel + expNoise;
            case 'erlang'
                k = 2; lambda = 2;
                erlangNoise = sum(-log(rand([size(channel) k])),3) / lambda;
                erlangNoise = mat2gray(erlangNoise);
                noisyChannel = im2double(channel) + 0.2 * erlangNoise;
                noisyChannel = min(noisyChannel, 1);
            case 'impulse'
                noisyChannel = imnoise(channel, 'salt & pepper', 0.05);
            case 'uniform'
                uniformNoise = 0.05 * (2*rand(size(channel)) - 1);
                noisyChannel = channel + uniformNoise;
            otherwise
                noisyChannel = channel;
        end
    end

    function applyBlur()
        if isempty(imgNoisy)
            uialert(fig,'Please add noise first.','Error');
            return;
        end
        h = fspecial('motion', 15, 45);                 
        imgNoisy = imfilter(imgNoisy, h, 'replicate');
        imshow(imgNoisy, 'Parent', axNoisy);
        updateHistogram(axHistNoisy, imgNoisy);
    end

    function recoverImage()
        if isempty(imgNoisy)
            uialert(fig,'Please add noise first.','Error');
            return;
        end
        imgRecovered = im2double(imgNoisy);
        for c = 1:3
            imgRecovered(:,:,c) = wiener2(imgRecovered(:,:,c), [5 5]);  % Better restoration
        end
        imshow(imgRecovered, 'Parent', axRecovered);
        updateHistogram(axHistRecovered, im2uint8(imgRecovered));
    end

    function checkPSNROriginal()
        if isempty(imgNoisy) || isempty(imgOriginal)
            uialert(fig,'Please load an image and add noise first.','Error');
            return;
        end
        val = psnr(im2double(imgNoisy), im2double(imgOriginal));
        uialert(fig, sprintf('PSNR between Original and Noisy Image: %.2f dB', val), 'Quality Check');    
    end

    function checkPSNRRecovered()
        if isempty(imgRecovered) || isempty(imgOriginal)
            uialert(fig,'Please recover the image first.','Error');
            return;
        end
        val = psnr(im2double(imgRecovered), im2double(imgOriginal));
        uialert(fig, sprintf('PSNR between Original and Recovered Image: %.2f dB', val), 'Quality Check');
    end

    function updateHistogram(ax, image)
        if size(image,3) == 3
            grayImage = rgb2gray(image);
        else
            grayImage = image;
        end
        cla(ax);
        histogram(ax, grayImage(:), 50, 'FaceColor', [0.4 0.6 0.8]);
        ax.XLim = [0 255];
    end
end
