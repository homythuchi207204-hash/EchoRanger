function [x, fs, info] = er_loadWav(filename)
    %ER_LOADWAV Đọc và kiểm tra file WAV (dùng audioread), dùng chung cho dashboard và test.
    %   [x, fs, info] = er_loadWav(filename)
    %   x    : vector cột (double), kênh 1 (kênh micro), biên độ [-1, 1]
    %   fs   : tần số lấy mẫu (Hz)
    %   info : struct gồm Name, Path, NumSamples, Duration (s), SampleRate, NumChannels
    %
    %   Lỗi (mã định danh):
    %     EchoRanger:FileNotFound   file không tồn tại
    %     EchoRanger:BadExtension   không phải .wav
    %     EchoRanger:UnreadableFile audioread không đọc được (file hỏng)
    %     EchoRanger:EmptySignal    file không có mẫu nào
    %     EchoRanger:InvalidSamples dữ liệu chứa NaN/Inf
    %     EchoRanger:InvalidFs      tần số lấy mẫu không hợp lệ

    arguments
        filename (1,1) string
    end

    if ~isfile(filename)
        error('EchoRanger:FileNotFound', 'Không tìm thấy file: %s', filename);
    end
    [folder, name, ext] = fileparts(filename);
    if ~strcmpi(ext, '.wav')
        error('EchoRanger:BadExtension', 'Chỉ hỗ trợ file .wav (nhận được "%s").', ext);
    end

    try
        [y, fs] = audioread(filename);
    catch ME
        error('EchoRanger:UnreadableFile', 'Không đọc được file WAV (có thể bị hỏng): %s', ME.message);
    end

    if isempty(y)
        error('EchoRanger:EmptySignal', 'File WAV không chứa mẫu nào.');
    end
    if ~(isscalar(fs) && isfinite(fs) && fs > 0)
        error('EchoRanger:InvalidFs', 'Tần số lấy mẫu không hợp lệ.');
    end
    if any(~isfinite(y), 'all')
        error('EchoRanger:InvalidSamples', 'Dữ liệu chứa giá trị NaN hoặc Inf.');
    end

    x = y(:, 1);
    info = struct('Name', name + ext, 'Path', string(folder), ...
            'NumSamples', numel(x), 'Duration', numel(x) / fs, ...
            'SampleRate', fs, 'NumChannels', size(y, 2));
end


