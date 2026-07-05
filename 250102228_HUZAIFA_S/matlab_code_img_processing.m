% Phase 1. reading  the corrupted image
originalImage = imread('D:\college\summer projects\signal_ps\cursed images\cursed_schematic_05.png'); 

% to know the shape of the image 
[imageHeight, imageWidth, numberOfColorChannels] = size(originalImage);
fprintf('The image size is %d x %d pixels.\n', imageWidth, imageHeight);

% 2. Appling  the median filter
% The [3 3] defines a 3x3 pixel neighborhood for the filter to evaluate.
%here kind of all our images have black boundaries so zero padding will
%work fine 
cleanedImage = medfilt2(originalImage, [3 3]);

% Phase 2: THE FREQUENCY ANALYSIS 

% 1. Transform: 2D FFT and Shift
% Convert the image to double precision for accurate mathematical operations
F = fft2(double(cleanedImage)); 
% Shift the zero-frequency (DC) component to the center of the spectrum
F_shifted = fftshift(F); 

% 2. Identify Noise: Calculate the Magnitude Spectrum
mag_spectrum_vis = log(1 + abs(F_shifted)); 
mag_spectrum_raw = abs(F_shifted);

% 3. Mask: AUTOMATED PEAK DETECTION
[M, N] = size(cleanedImage);
center_u = ceil(M/2);
center_v = ceil(N/2);

% Start with a mask of all 1s (letting all frequencies pass)
freq_mask = ones(M, N);

% Define the core protection zone FIRST so we don't accidentally detect the blueprint as noise
radius = 15; 
[U, V] = meshgrid(1:N, 1:M);
core_protection = (U - center_v).^2 + (V - center_u).^2 <= radius^2;

% Create a copy of the magnitude spectrum and zero out the center
% This prevents the massive DC spike from ruining our statistical threshold
mag_for_detection = mag_spectrum_raw;
mag_for_detection(core_protection) = 0; 

% AUTOMATION: Calculate a dynamic threshold based on the image's own frequencies
% Any frequency spike that is 5 standard deviations above the mean is flagged as noise
mean_mag = mean(mag_for_detection(:));
std_mag = std(mag_for_detection(:));
noise_threshold = mean_mag + (5 * std_mag);

% Find all pixels exceeding the threshold (the noise peaks)
detected_peaks = mag_for_detection > noise_threshold;

% Dilate the detected peaks slightly to create robust "notches"
% This ensures we block the entire spike, not just the single brightest pixel
se = strel('disk', 2);
automated_noise_mask = imdilate(detected_peaks, se);

% Apply the automated mask (Set the masked areas to 0)
freq_mask(automated_noise_mask) = 0;

% Force the protected center back to 1 just to be absolutely safe
freq_mask(core_protection) = 1; 

% Apply the mask to the shifted FFT
F_filtered = F_shifted .* freq_mask;

% 4. Restore: Inverse FFT
% Shift back, then apply the inverse transform
F_inv_shift = ifftshift(F_filtered);
% Take the real part to drop any tiny imaginary rounding errors
restoredImage = real(ifft2(F_inv_shift)); 
% Normalize the restored image to 0-255 so it displays correctly as a uint8 image
restoredImage = uint8(255 * mat2gray(restoredImage));

% Phase 3: VISUAL OUTPUT 
% Create the figure (6-panel figure)
figure;

% 1. Original
subplot(2, 3, 1);
imshow(originalImage);
title('1. Corrupted Image');

% 2. Spatially Cleaned
subplot(2, 3, 2);
imshow(cleanedImage);
title('2. Spatial Filtering (Median)');

% 3. Magnitude Spectrum
subplot(2, 3, 3);
imshow(mag_spectrum_vis, []); % The [] scales the display automatically
title('3. FFT Magnitude Spectrum');

% 4. Frequency Mask (Now shows the automated scattered dots instead of lines)
subplot(2, 3, 4);
imshow(freq_mask, []);
title('4. Automated Peak Detection Mask');

%  ENHANCEMENT FOR PANEL 5 (SOFTENED CONTRAST)
% imadjust syntax: imadjust(Image, [low_in high_in], [low_out high_out], gamma)
% 1. [] tells MATLAB to use the default input limits.
% 2. [0.1 0.9] restricts the output. Instead of pure black (0) and pure white (1), 
%    it caps the extremes at dark gray and light gray.
% 3. 0.8 is the Gamma curve. A value < 1 boosts the mid-tones to reveal more detail.
enhancedImage = imadjust(restoredImage, [], [0.02 1], 2);

% 5. Final Restored Image (Grayscale Analysis)
subplot(2, 3, 5);
imshow(enhancedImage);
title('5. Final Restored Blueprint');

% ENHANCEMENT FOR PANEL 6 (BLUEPRINT COLOR MAPPING)
% 6. Apply a custom colormap to give the restored image a classic blueprint aesthetic
subplot(2, 3, 6);
imshow(enhancedImage);
% Creating a custom colormap: Dark blue to White 
% (R goes 0 to 1, G goes 0.2 to 1, B goes 0.6 to 1)
blueprint_cmap = [linspace(0, 1, 256)', linspace(0.2, 1, 256)', linspace(0.6, 1, 256)'];
colormap(gca, blueprint_cmap);
title('6. Blueprint Color Mapping');