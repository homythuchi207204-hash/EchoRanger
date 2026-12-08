classdef TestPipeline < EchoRangerTestBase
    %TESTPIPELINE Test end-to-end pipeline tham chiếu (TV8, Tuần 2–3): sai số khoảng cách, đa mục tiêu,
    %   báo động giả, nội suy dưới mẫu, vận tốc. Dùng er_makeFrame (độ trễ lẻ, có đáp án biết trước).

    methods (TestMethodSetup)
        function seedRng(testCase)
            s = rng;
            testCase.addTeardown(@() rng(s));
            rng(1);
        end
    end

    methods (Test)
        function distanceAccuracyAtHighSnr(testCase)
            cfg = er_config;
            for d = [0.3 0.5 1 2 3 4 5]
                out = er_pipeline(er_makeFrame(cfg, d, 20), cfg);
                testCase.verifyNumElements(out.distance, 1, sprintf('d = %.1f m', d));
                testCase.verifyEqual(out.distance, d, 'AbsTol', testCase.TolDistance);
            end
        end

        function lowSnrStillDetects(testCase)
            cfg = er_config;
            for k = 1:20
                out = er_pipeline(er_makeFrame(cfg, 2.0, 10), cfg);
                testCase.verifyNumElements(out.distance, 1);
                testCase.verifyEqual(out.distance, 2.0, 'AbsTol', testCase.TolDistance);
            end
        end

        function subSampleInterpolationBeatsIntegerSample(testCase)
            cfg = er_config;
            for d = [1.0013 2.0027 3.0041]
                out = er_pipeline(er_makeFrame(cfg, d, 30), cfg);
                [~, j] = min(abs(out.distance - d));                   % đỉnh gần mục tiêu nhất
                dInt = cfg.c * (out.peakIdx(j) - 1) / cfg.fs / 2;      % không nội suy
                testCase.verifyLessThanOrEqual(abs(out.distance(j) - d), abs(dInt - d));
            end
        end

        function twoTargetsResolved(testCase)
            cfg = er_config;
            out = er_pipeline(er_makeFrame(cfg, [1.0 1.5], 20), cfg);
            testCase.verifyNumElements(out.distance, 2);
            testCase.verifyEqual(out.distance, [1.0; 1.5], 'AbsTol', testCase.TolDistance);
        end

        function closeTargetsResolvedAt6cm(testCase)
            % Phân giải lý thuyết c/(2B) = 1,7 cm; thực tế với cửa sổ Hann và CFAR khoảng 6 cm.
            cfg = er_config;
            out = er_pipeline(er_makeFrame(cfg, [1.0 1.06], 20), cfg);
            testCase.verifyNumElements(out.distance, 2);
        end

        function noiseOnlyKeepsFalseAlarmLow(testCase)
            cfg = er_config;
            n = 100;  falseFrames = 0;
            for k = 1:n
                out = er_pipeline(er_makeFrame(cfg, [], 10), cfg);   % chỉ có xung rò và nhiễu
                falseFrames = falseFrames + ~isempty(out.distance);
            end
            testCase.verifyLessThanOrEqual(falseFrames / n, 0.02);
        end

        function velocityFromTrackSign(testCase)
            t = (0:9).' * 0.04;
            testCase.verifyEqual(er_velocityFromTrack(t, 3 - 1.0 * t), 1.0, 'AbsTol', 0.05);    % lại gần
            testCase.verifyEqual(er_velocityFromTrack(t, 2 + 0.5 * t), -0.5, 'AbsTol', 0.05);   % ra xa
            testCase.verifyTrue(isnan(er_velocityFromTrack(t(1:2), [1; 1])));                  % thiếu điểm
        end

        function streamingVelocityEndToEnd(testCase)
            cfg = er_config;
            scen = struct('d0', 3.0, 'v', 1.0, 'snr', 20);
            n = 30;  t = zeros(n, 1);  d = nan(n, 1);
            for k = 1:n
                x = er_streamFrame(cfg, scen, k);
                out = er_pipeline(x, cfg);
                t(k) = (k - 1) * cfg.PRI;
                if ~isempty(out.distance), d(k) = out.distance(1); end
            end
            testCase.verifyEqual(er_velocityFromTrack(t(end-9:end), d(end-9:end)), 1.0, 'AbsTol', 0.2);
        end

        function hooksReplaceReferenceStages(testCase)
            cfg = er_config;
            cfg.hooks.bandpass = @(x) x;                              % hook "thành viên" giả: không lọc
            out = er_pipeline(er_makeFrame(cfg, 1.5, 20), cfg);
            testCase.verifyEqual(out.used.bandpass, 'thành viên');
            testCase.verifyEqual(out.used.matchedFilter, 'tham chiếu');
        end

        function soundSpeedFormula(testCase)
            testCase.verifyEqual(er_soundSpeed(20), 343.42, 'AbsTol', 0.01);
            testCase.verifyGreaterThan(er_soundSpeed(30), er_soundSpeed(10));
        end

        function errorTableMeetsToleranceAtSnr10AndAbove(testCase)
            T = er_errorTable(er_config, "", 10);
            good = T(T.snr_dB >= 10, :);
            testCase.verifyTrue(all(good.pass), ...
                    sprintf('Có %d ô vượt dung sai hoặc bỏ sót mục tiêu.', nnz(~good.pass)));
        end
    end
end


