classdef TestChirp < EchoRangerTestBase
%TESTCHIRP Mẫu test module tạo chirp (TV1). Chữ ký đề xuất:
%   s = generateChirp(fs, f0, f1, T)   % vector cột, cửa sổ Hann

    methods (Test)
        function lengthMatchesDuration(testCase)
            testCase.requireFunction('generateChirp');
            s = generateChirp(testCase.Fs, testCase.F0, testCase.F1, testCase.T);
            testCase.verifySize(s, [round(testCase.T * testCase.Fs) 1]);
        end

        function energyInsideBand(testCase)
            testCase.requireFunction('generateChirp');
            s = generateChirp(testCase.Fs, testCase.F0, testCase.F1, testCase.T);
            n = 2^nextpow2(numel(s) * 8);
            P = abs(fft(s, n)).^2;   f = (0:n-1).' * testCase.Fs / n;
            inBand = sum(P(f >= testCase.F0 & f <= testCase.F1));
            testCase.verifyGreaterThan(inBand / sum(P(f <= testCase.Fs/2)), 0.9);
        end
    end
end
