classdef TestMatchedFilter < EchoRangerTestBase
%TESTMATCHEDFILTER Mẫu test bộ lọc phối hợp / nén xung (TV3). Chữ ký đề xuất:
%   r = matchedFilter(x, ref)   % đầu ra nén xung, cùng độ dài x

    methods (Test)
        function peakAtTrueDelay(testCase)
            testCase.requireFunction('matchedFilter');
            [x, ref, delay] = testCase.makeSyntheticEcho(1.5, 20);
            r = abs(matchedFilter(x, ref));
            win = delay-50 : delay+50;                   % bỏ qua đỉnh rò ở 0
            [~, k] = max(r(win));
            % TODO(TV4): chốt quy ước trễ (có/không bù N-1), rồi verifyEqual chặt hơn
            testCase.verifyEqual(win(k), delay, 'AbsTol', 2);
        end

        function snrImproves(testCase)
            testCase.requireFunction('matchedFilter');
            % TODO(TV4): SNR đầu ra nén xung > SNR đầu vào (đo bằng đỉnh/độ lệch chuẩn nhiễu)
        end
    end
end
