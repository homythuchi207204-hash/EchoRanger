classdef TestDashboardStream < EchoRangerTestBase
    %TESTDASHBOARDSTREAM Dashboard v1/v2 (TV8): hiển thị đầu ra pipeline, streaming mô phỏng, hẹn giờ.

    methods (TestMethodSetup)
        function seedRng(testCase)
            s = rng;
            testCase.addTeardown(@() rng(s));
            rng(2);
        end
    end

    methods (Test)
        function loadFileShowsPipelineResult(testCase)
            fn = [tempname '.wav'];
            testCase.addTeardown(@() delete(fn));
            generateSampleWav(fn, 1.5, 20);
            app = EchoRangerDashboard;
            testCase.addTeardown(@() delete(app));
            app.loadFile(fn);
            testCase.verifyNumElements(app.Result.distance, 1);
            testCase.verifyEqual(app.Result.distance, 1.5, 'AbsTol', testCase.TolDistance);
            testCase.verifyNotEmpty(app.AxFiltered.Children);       % tab lọc đã vẽ
            testCase.verifyNotEmpty(app.AxCompressed.Children);     % tab nén xung + CFAR đã vẽ
        end

        function streamStepTracksTarget(testCase)
            app = EchoRangerDashboard;
            testCase.addTeardown(@() delete(app));
            app.D0Field.Value = 3;  app.VField.Value = 1;  app.SnrField.Value = 20;
            for k = 1:15
                app.stepStream();
            end
            testCase.verifyEqual(app.Stream.k, 15);
            testCase.verifyEqual(app.Stream.d(end), app.Stream.dTrue(end), 'AbsTol', testCase.TolDistance);
            testCase.verifyEqual(app.Stream.v(end), 1.0, 'AbsTol', 0.2);
            testCase.verifySubstring(app.DistLabel.Text, 'm');
        end

        function startStopStreamTimer(testCase)
            app = EchoRangerDashboard;
            testCase.addTeardown(@() delete(app));
            app.startStream();
            pause(0.6);
            app.stopStream();
            k = app.Stream.k;
            testCase.verifyGreaterThan(k, 3);
            pause(0.2);
            testCase.verifyEqual(app.Stream.k, k);                  % đã dừng hẳn
            testCase.verifyEqual(char(app.StartButton.Enable), 'on');
        end
    end
end


