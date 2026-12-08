classdef TestTeamModules < EchoRangerTestBase
    %TESTTEAMMODULES Kiểm tra module thật của thành viên khi đã cắm vào app/er_teamHooks.m (TV8).
    %   Hook nào chưa cắm thì test tương ứng SKIP (Incomplete) – bình thường khi module chưa nộp.
    %   Mỗi test ghi rõ mã ca thử (TC-xx) trong bảng kế hoạch kiểm thử.

    methods (Access = private)
        function h = requireHook(testCase, name)
            hooks = er_teamHooks();
            testCase.assumeTrue(isfield(hooks, name) && isa(hooks.(name), 'function_handle'), ...
                    sprintf('Chưa cắm hook "%s" trong app/er_teamHooks.m – bỏ qua.', name));
            h = hooks.(name);
        end
    end

    methods (Test)
        function chirpLengthAndBand(testCase)          % TC-01, TC-02 (TV1)
            h = testCase.requireHook('chirp');
            s = h(er_config);  s = s(:);
            testCase.verifyEqual(numel(s), round(testCase.T * testCase.Fs), 'AbsTol', 1);
            testCase.verifyLessThanOrEqual(max(abs(s)), 1 + 1e-9);
            n = 2^nextpow2(numel(s) * 8);
            P = abs(fft(s, n)).^2;   f = (0:n-1).' * testCase.Fs / n;
            inBand = sum(P(f >= testCase.F0 & f <= testCase.F1));
            testCase.verifyGreaterThan(inBand / sum(P(f <= testCase.Fs/2)), 0.9);
        end

        function bandpassPassesAndBlocks(testCase)     % TC-21, TC-22 (TV3)
            h = testCase.requireHook('bandpass');
            t = (0:4799).' / testCase.Fs;
            x1 = sin(2*pi*10e3*t);   y1 = h(x1);  y1 = y1(:);
            testCase.verifyEqual(numel(y1), numel(x1));
            testCase.verifyGreaterThan(rms(y1(1000:end-1000)) / rms(x1(1000:end-1000)), 0.9);
            x2 = sin(2*pi*1e3*t);    y2 = h(x2);  y2 = y2(:);
            att_dB = 20*log10(rms(y2(1000:end-1000)) / rms(x2(1000:end-1000)));
            testCase.verifyLessThan(att_dB, -40);
        end

        function matchedFilterPeakAtTrueDelay(testCase)  % TC-10 (TV4)
            h = testCase.requireHook('matchedFilter');
            [x, ref, delay] = testCase.makeSyntheticEcho(1.5, 20);
            r = abs(h(x, ref));  r = r(:);
            win = delay-50 : delay+50;
            [~, k] = max(r(win));
            % Quy ước chung: đầu ra dài bằng x, echo trễ D mẫu cho đỉnh tại mẫu D+1.
            testCase.verifyEqual(win(k), delay + 1, 'AbsTol', 2);
        end

        function matchedFilterImprovesSnr(testCase)      % TC-11 (TV4)
            h = testCase.requireHook('matchedFilter');
            [x, ref, delay] = testCase.makeSyntheticEcho(1.5, 10);
            r = abs(h(x, ref));  r = r(:);
            win = delay-50 : delay+50;
            snrIn  = 0.2 / std(x(2000:end));
            snrOut = max(r(win)) / std(r(2000:end));
            testCase.verifyGreaterThan(snrOut, snrIn);
        end

        function envelopeNonNegative(testCase)           % TC-13 (TV5)
            h = testCase.requireHook('envelope');
            t = (0:999).' / testCase.Fs;
            env = h(sin(2*pi*10e3*t));  env = env(:);
            testCase.verifyGreaterThanOrEqual(env, 0);
            testCase.verifyEqual(mean(env(100:end-100)), 1, 'AbsTol', 0.05);
        end

        function detectPeaksSingleEcho(testCase)         % TC-14 (TV5)
            h = testCase.requireHook('detectPeaks');
            [x, ref, delay] = testCase.makeSyntheticEcho(1.5, 20);
            env = er_ref_envelope(er_ref_matchedFilter(x, ref));
            idx = h(env);  idx = idx(:);
            idx = idx(idx - 1 > 60);                      % bỏ đỉnh rò ở độ trễ 0
            testCase.verifyNumElements(idx, 1);
            testCase.verifyEqual(idx, delay + 1, 'AbsTol', 3);
        end

        function velocityFromTrackApproaching(testCase)  % TC-18 (TV7)
            h = testCase.requireHook('velocity');
            t = (0:9).' * 0.04;
            v = h(t, 3 - 1.0 * t);
            testCase.verifyGreaterThan(v, 0);
            testCase.verifyEqual(v, 1.0, 'AbsTol', 0.2);
        end
    end
end


