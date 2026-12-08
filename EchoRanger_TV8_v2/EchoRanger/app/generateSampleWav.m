function filename = generateSampleWav(filename, distance_m, snr_dB)
    %GENERATESAMPLEWAV Tạo WAV mẫu (chirp + 1 echo + nhiễu) để test dashboard
    %   khi TV1/TV2 chưa nộp module thật. Chỉ dùng tạm trong Tuần 1.
    %   filename   : đường dẫn WAV (mặc định data/sample_chirp_echo.wav)
    %   distance_m : khoảng cách mục tiêu giả lập (mặc định 1.5 m)
    %   snr_dB     : SNR của echo so với nhiễu (mặc định 20 dB)

    arguments
        filename   (1,1) string = fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'sample_chirp_echo.wav')
        distance_m (1,1) double = 1.5
        snr_dB     (1,1) double = 20
    end

    fs = 48000;  c = 343;               % tốc độ âm ~ 20 °C
    T  = 8e-3;   f0 = 5e3;  f1 = 15e3;  % chirp 5–15 kHz, 8 ms
    N  = round(T * fs);
    t  = (0:N-1).' / fs;
    chirpSig = chirp(t, f0, T, f1) .* hann(N, 'periodic');

    total = round(0.1 * fs);            % cửa sổ ghi 100 ms
    x = zeros(total, 1);
    x(1:N) = chirpSig;                  % xung phát (rò trực tiếp loa -> micro)

    delay = round(2 * distance_m / c * fs);
    echo  = 0.2 * chirpSig;
    x(delay+1 : delay+N) = x(delay+1 : delay+N) + echo;

    sigPow   = mean(echo.^2);
    noiseStd = sqrt(sigPow / 10^(snr_dB/10));
    x = x + noiseStd * randn(total, 1);
    x = x / max(abs(x)) * 0.9;          % tránh clipping

    folder = fileparts(filename);
    if strlength(folder) > 0 && ~isfolder(folder), mkdir(folder); end
    audiowrite(filename, x, fs);
end


