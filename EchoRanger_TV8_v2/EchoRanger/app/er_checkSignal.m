function q = er_checkSignal(x, ~)
    %ER_CHECKSIGNAL Kiểm tra nhanh chất lượng tín hiệu thu trước khi đưa vào các khối xử lý.
    %   q = er_checkSignal(x, fs) trả struct:
    %     Peak, RMS, DCOffset, ClipPercent, NoiseStd (ước lượng bền vững), PeakToNoise_dB,
    %     Messages : cell các dòng nhận xét ("OK: ..." hoặc "CẢNH BÁO: ...")
    %     IsOK     : true nếu không có cảnh báo
    %   Ngưỡng là giá trị khởi đầu, nhóm có thể chỉnh sau khi có dữ liệu đo thật.

    x = x(:);
    q.Peak        = max(abs(x));
    q.RMS         = sqrt(mean(x.^2));
    q.DCOffset    = mean(x);
    q.ClipPercent = 100 * mean(abs(x) >= 0.99);
    dx = diff(x);                                                % sai phân loại bỏ thành phần tín hiệu chậm (sin/chirp)
    q.NoiseStd    = median(abs(dx - median(dx))) / 0.6745 / sqrt(2);  % MAD sai phân -> độ lệch chuẩn nhiễu
    q.PeakToNoise_dB = 20 * log10(q.Peak / max(q.NoiseStd, eps));

    msgs = {};
    if q.Peak < 0.01
        msgs{end+1} = 'CẢNH BÁO: tín hiệu quá nhỏ (đỉnh < 0.01) – kiểm tra micro/mức ghi.';
    end
    if q.ClipPercent > 0.1
        msgs{end+1} = sprintf('CẢNH BÁO: bị clipping (%.2f%% mẫu chạm ±1) – giảm mức ghi/phát.', q.ClipPercent);
    end
    if abs(q.DCOffset) > 0.05 * max(q.Peak, eps)
        msgs{end+1} = sprintf('CẢNH BÁO: lệch DC = %.4f – nên bỏ trung bình trước khi lọc.', q.DCOffset);
    end
    if q.PeakToNoise_dB < 10
        msgs{end+1} = sprintf('CẢNH BÁO: đỉnh/nhiễu chỉ %.1f dB – SNR thấp.', q.PeakToNoise_dB);
    end

    q.IsOK = isempty(msgs);
    if q.IsOK
        msgs = {sprintf('OK: không clipping, DC thấp, đỉnh/nhiễu ≈ %.1f dB.', q.PeakToNoise_dB)};
    end
    q.Messages = msgs(:);
end


