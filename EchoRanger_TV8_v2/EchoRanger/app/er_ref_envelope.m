function env = er_ref_envelope(r)
    %ER_REF_ENVELOPE Đường bao biên độ bằng biến đổi Hilbert.
    env = abs(hilbert(r(:)));
end


