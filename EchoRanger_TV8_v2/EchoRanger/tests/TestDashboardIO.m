classdef TestDashboardIO < EchoRangerTestBase
    %TESTDASHBOARDIO Test đọc/kiểm tra WAV, kiểm tra chất lượng, khởi tạo dashboard (TV8).

    properties
        TmpDir
    end

    methods (TestMethodSetup)
        function makeTmp(testCase)
            testCase.TmpDir = tempname;
            mkdir(testCase.TmpDir);
            testCase.addTeardown(@() rmdir(testCase.TmpDir, 's'));
        end
    end

    methods (Test)
        function loadMonoKeepsFsAndInfo(testCase)
            x = 0.5 * sin(2*pi*1e3*(0:4799).'/48000);
            fn = fullfile(testCase.TmpDir, 'mono.wav');
            audiowrite(fn, x, 48000);

            [y, fs, info] = er_loadWav(fn);
            testCase.verifyEqual(fs, 48000);
            testCase.verifySize(y, [4800 1]);
            testCase.verifyEqual(y, x, 'AbsTol', 1e-3);        % lượng tử hoá 16 bit
            testCase.verifyEqual(info.Name, "mono.wav");
            testCase.verifyEqual(info.NumSamples, 4800);
            testCase.verifyEqual(info.Duration, 0.1, 'AbsTol', 1e-9);
            testCase.verifyEqual(info.NumChannels, 1);
        end

        function loadStereoTakesChannel1(testCase)
            n = (0:999).';
            L = 0.3 * sin(2*pi*n/50);   R = 0.6 * ones(1000, 1);
            fn = fullfile(testCase.TmpDir, 'stereo.wav');
            audiowrite(fn, [L R], 44100);

            [y, fs, info] = er_loadWav(fn);
            testCase.verifyEqual(fs, 44100);
            testCase.verifyEqual(y, L, 'AbsTol', 1e-3);
            testCase.verifyEqual(info.NumChannels, 2);
        end

        function missingFileThrows(testCase)
            testCase.verifyError(@() er_loadWav(fullfile(testCase.TmpDir, 'khong_co.wav')), ...
                    'EchoRanger:FileNotFound');
        end

        function wrongExtensionThrows(testCase)
            fn = fullfile(testCase.TmpDir, 'data.txt');
            fid = fopen(fn, 'w'); fprintf(fid, 'abc'); fclose(fid);
            testCase.verifyError(@() er_loadWav(fn), 'EchoRanger:BadExtension');
        end

        function corruptedWavThrows(testCase)
            fn = fullfile(testCase.TmpDir, 'hong.wav');
            fid = fopen(fn, 'w'); fwrite(fid, uint8(1:50)); fclose(fid);   % không phải WAV thật
            testCase.verifyError(@() er_loadWav(fn), 'EchoRanger:UnreadableFile');
        end

        function qualityDetectsClippingAndSilence(testCase)
            clipped = max(min(3*sin(2*pi*(0:999).'/40), 1), -1);
            q1 = er_checkSignal(clipped, 48000);
            testCase.verifyFalse(q1.IsOK);
            testCase.verifyGreaterThan(q1.ClipPercent, 0.1);

            q2 = er_checkSignal(1e-4 * randn(1000, 1), 48000);
            testCase.verifyFalse(q2.IsOK);                      % quá nhỏ

            q3 = er_checkSignal(0.5 * sin(2*pi*(0:999).'/40) + 1e-3*randn(1000,1), 48000);
            testCase.verifyTrue(q3.IsOK);
        end

        function sampleWavHasExpectedFormat(testCase)
            fn = generateSampleWav(fullfile(testCase.TmpDir, 'sample.wav'), 1.0, 20);
            [y, fs] = er_loadWav(fn);
            testCase.verifyEqual(fs, 48000);
            testCase.verifyLessThanOrEqual(max(abs(y)), 1);
        end

        function dashboardOpensAndLoadsFile(testCase)
            fn = generateSampleWav(fullfile(testCase.TmpDir, 'sample.wav'));
            app = EchoRangerDashboard;
            testCase.addTeardown(@() delete(app));
            testCase.verifyTrue(isvalid(app.UIFigure));
            app.loadFile(fn);
            testCase.verifyNotEmpty(app.AxWave.Children);       % đã vẽ dạng sóng
            testCase.verifyNotEmpty(app.AxSpec.Children);       % đã vẽ phổ
            testCase.verifyEqual(app.InfoTable.Data{1, 2}, 'sample.wav');
        end
    end
end


