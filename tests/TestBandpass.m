classdef TestBandpass < EchoRangerTestBase
%TESTBANDPASS Mẫu test lọc thông dải (chưa có chủ trong phân công Tuần 1 – nhóm quyết định giữ hay bỏ). Chữ ký đề xuất:
%   y = bandpassFilter(x, fs, f0, f1)

    methods (Test)
        function passesInBandTone(testCase)
            testCase.requireFunction('bandpassFilter');
            t = (0:4799).' / testCase.Fs;
            x = sin(2*pi*10e3*t);
            y = bandpassFilter(x, testCase.Fs, testCase.F0, testCase.F1);
            % bỏ phần quá độ đầu/cuối, biên độ phải còn ≥ 90%
            testCase.verifyGreaterThan(rms(y(1000:end-1000)) / rms(x(1000:end-1000)), 0.9);
        end

        function attenuatesOutOfBandTone(testCase)
            testCase.requireFunction('bandpassFilter');
            t = (0:4799).' / testCase.Fs;
            x = sin(2*pi*1e3*t);
            y = bandpassFilter(x, testCase.Fs, testCase.F0, testCase.F1);
            att_dB = 20*log10(rms(y(1000:end-1000)) / rms(x(1000:end-1000)));
            testCase.verifyLessThan(att_dB, -40);
        end
    end
end
