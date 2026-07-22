% Preprocessing
fs = 1000; % Sampling rate of 500Hz -> why was this specific rate chosen?
data = readmatrix('dummy_emg_data.txt');
emg_raw = data(:, 1); % Assign all rows and first column of matrix to the emg_raw variable
emg_demeaned = emg_raw - mean(emg_raw); % remove DC offset, signal shifted so mean is zero
bandpass_order = 4;
bandpass_freq = [20 150]; % Keep frequencies between 20 and 150 Hz
[b_bp, a_bp] = butter(bandpass_order, bandpass_freq/(fs/2), 'bandpass'); % 4th-order Butterworth bandpass filter that keeps signals in range 20-150Hz
emg_filtered = filtfilt(b_bp, a_bp, emg_demeaned); % Applies filter created above to signal in two passes: forward and backward

% Rectification
emg_rectified = abs(emg_filtered);

% Envelope
% 10th‑order Butterworth lowpass filter with 4 Hz cutoff, smooths out signal
lowpass_order = 4; 
lowpass_cutoff = 4;  % Cutoff frequency in Hz
[b_lp, a_lp] = butter(lowpass_order, lowpass_cutoff/(fs/2), 'low');
emg_envelope = filtfilt(b_lp, a_lp, emg_rectified);

% Normalization
emg_normalized = emg_envelope / max(emg_envelope);
emg_normalized(emg_normalized < 0) = 0;
plot(emg_normalized)