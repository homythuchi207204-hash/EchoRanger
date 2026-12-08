function c = er_soundSpeed(tempC)
    %ER_SOUNDSPEED Tốc độ âm trong không khí theo nhiệt độ (°C): c = 331.3 + 0.606*T.
    %   Dùng để hiệu chỉnh khi nhiệt độ phòng khác 20 °C:  cfg = er_config('c', er_soundSpeed(30));
    c = 331.3 + 0.606 * tempC;
end


