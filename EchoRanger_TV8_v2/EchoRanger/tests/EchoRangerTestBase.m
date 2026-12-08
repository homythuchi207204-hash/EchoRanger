classdef (Abstract) EchoRangerTestBase < matlab.unittest.TestCase
    %ECHORANGERTESTBASE Lớp cơ sở chung cho mọi unit test của EchoRanger.
    %   Mỗi TV viết test cho module của mình bằng cách kế thừa lớp này:
    %       classdef TestBandpass < EchoRangerTestBase
    %   Lớp cung cấp: hằng số hệ thống, tín hiệu echo tổng hợp có độ trễ biết
    %   trước, và đường dẫn tới thư mục app/ + data/.

    properties (Constant)
        Fs  = 48000;      % Hz
        C   = 343;        % m/s (20 °C)
        F0  = 5e3;        % Hz – đầu băng chirp
        F1  = 15e3;       % Hz – cuối băng chirp
        T   = 8e-3;       % s  – độ dài chirp
        TolDistance = 0.02;   % m – sai số khoảng cách cho phép (có thể chỉnh)
    end

    methods (TestClassSetup)
        function addProjectPaths(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture( ...
                    matlab.unittest.fixtures.PathFixture(fullfile(root, 'app')));
            % Module của các TV: đặt trong src/ (thư mục này có thể chưa tồn tại ở T1)
            src = fullfile(root, 'src');
            if isfolder(src)
                testCase.applyFixture(matlab.unittest.fixtures.PathFixture(src));
            end
        end
    end

    methods
        function requireFunction(testCase, name)
            %REQUIREFUNCTION Bỏ qua test (Incomplete) nếu module chưa nộp.
            testCase.assumeNotEmpty(which(name), ...
                    sprintf('Chưa có hàm %s (module chưa nộp) – bỏ qua.', name));
        end
    end

    methods (Static)
        function [x, ref, delaySamples] = makeSyntheticEcho(distance_m, snr_dB)
            %MAKESYNTHETICECHO Chuỗi thu = xung rò + 1 echo trễ 2d/c + nhiễu.
            %   ref: chirp tham chiếu; delaySamples: trễ echo (mẫu), biết trước.
            fs = EchoRangerTestBase.Fs;
            N  = round(EchoRangerTestBase.T * fs);
            t  = (0:N-1).' / fs;
            ref = chirp(t, EchoRangerTestBase.F0, EchoRangerTestBase.T, ...
                    EchoRangerTestBase.F1) .* hann(N, 'periodic');

            delaySamples = round(2 * distance_m / EchoRangerTestBase.C * fs);
            x = zeros(round(0.1 * fs), 1);
            x(1:N) = ref;
            x(delaySamples+1 : delaySamples+N) = x(delaySamples+1 : delaySamples+N) + 0.2 * ref;

            if nargin > 1 && isfinite(snr_dB)
                noiseStd = sqrt(mean((0.2*ref).^2) / 10^(snr_dB/10));
                x = x + noiseStd * randn(size(x));
            end
        end
    end
end


