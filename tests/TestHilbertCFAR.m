classdef TestHilbertCFAR < EchoRangerTestBase
%TESTHILBERTCFAR Mẫu test đường bao Hilbert + CFAR (TV5). Chữ ký đề xuất:
%   peaks = detectPeaks(r, fs)   % chỉ số mẫu của các đỉnh được phát hiện

    methods (Test)
        function envelopeIsNonNegative(testCase)
            t = (0:999).' / testCase.Fs;
            env = abs(hilbert(sin(2*pi*10e3*t)));        % kiểm tra nền tảng Hilbert
            testCase.verifyGreaterThanOrEqual(env, 0);
            testCase.verifyEqual(mean(env(100:end-100)), 1, 'AbsTol', 0.05);
        end

        function singleEchoGivesOnePeak(testCase)
            testCase.requireFunction('detectPeaks');
            % TODO(TV5): 1 echo (ngoài đỉnh rò) -> đúng 1 đỉnh quanh delay
        end

        function noiseOnlyKeepsFalseAlarmLow(testCase)
            testCase.requireFunction('detectPeaks');
            % TODO(TV5): nhiễu thuần, 100 lần chạy -> tỉ lệ báo động giả ≤ Pfa thiết kế
        end
    end
end
