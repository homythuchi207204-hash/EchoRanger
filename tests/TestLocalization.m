classdef TestLocalization < EchoRangerTestBase
%TESTLOCALIZATION Mẫu test định vị (TV4: công thức khoảng cách; TV6: nội suy, đa mục tiêu). Chữ ký đề xuất:
%   d = estimateDistance(peakIdx, fs, c)   % d = c*Δt/2 (m)

    methods (Test)
        function distanceFormula(testCase)
            testCase.requireFunction('estimateDistance');
            idx = round(2 * 3.0 / testCase.C * testCase.Fs);   % trễ ứng với 3 m
            d = estimateDistance(idx, testCase.Fs, testCase.C);
            testCase.verifyEqual(d, 3.0, 'AbsTol', testCase.TolDistance);
        end

        function parabolicInterpolationBeatsIntegerSample(testCase)
            testCase.requireFunction('parabolicInterp');
            % TODO(TV6): đỉnh parabol biết trước tại 10.3 mẫu -> nội suy sai số < 0.05 mẫu
        end

        function twoTargetsResolved(testCase)
            testCase.requireFunction('estimateDistance');
            % TODO(TV6): 2 echo cách nhau > giới hạn phân giải c/(2B) -> phát hiện đủ 2 mục tiêu
        end
    end
end
