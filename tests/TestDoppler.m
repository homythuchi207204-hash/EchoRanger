classdef TestDoppler < EchoRangerTestBase
%TESTDOPPLER Mẫu test Doppler (TV7, theo ghi chép Doppler Tuần 1). Chữ ký đề xuất:
%   v = estimateDoppler(pulseTrain, fs, f0, c)   % vận tốc (m/s), dương = lại gần

    methods (Test)
        function approachingTargetGivesPositiveVelocity(testCase)
            testCase.requireFunction('estimateDoppler');
            % TODO(TV7): chuỗi xung giả lập vật lại gần 1 m/s -> v > 0, |v - 1| < 0.2
        end

        function stationaryTargetGivesZero(testCase)
            testCase.requireFunction('estimateDoppler');
            % TODO(TV7): vật đứng yên -> |v| < ngưỡng độ phân giải vận tốc
        end
    end
end
