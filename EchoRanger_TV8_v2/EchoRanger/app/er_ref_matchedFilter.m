function r = er_ref_matchedFilter(x, ref)
    %ER_REF_MATCHEDFILTER Nén xung bằng tương quan chéo qua FFT (có bù số 0, không bị tích chập vòng).
    %   r(k) là tương quan tại độ trễ k-1 mẫu: echo trễ D mẫu cho đỉnh tại r(D+1). Cùng độ dài x.
    x = x(:);  ref = ref(:);
    n = 2^nextpow2(numel(x) + numel(ref) - 1);
    c = ifft(fft(x, n) .* conj(fft(ref, n)));
    r = real(c(1:numel(x)));
end


