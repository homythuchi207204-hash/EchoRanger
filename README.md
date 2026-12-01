# EchoRanger – Software Sonar (đo khoảng cách bằng sóng âm, ToF)

Chirp 5–15 kHz → phát/thu (fs = 48 kHz) → lọc phối hợp (xcorr) → đường bao Hilbert + CFAR → đỉnh (nội suy 3 điểm) → d = c·Δt/2.

```
app/           hàm dùng chung: er_loadWav, er_checkSignal, generateSampleWav
               EchoRangerDashboard.m = bản khởi tạo giao diện, chuyển cho TV7 phát triển trong App Designer
src/           module của từng thành viên (mỗi TV một file/hàm)
tests/         EchoRangerTestBase.m + Test<Module>.m (mỗi module một file)
data/          WAV mẫu, chirp.mat
docs/          kế hoạch kiểm thử, báo cáo tuần
test_results/  junit_*.xml, summary_*.txt – không commit
run_all_tests.m
```

## Chạy thử (MATLAB R2021a+, Signal Processing Toolbox)
```matlab
>> cd EchoRanger
>> addpath(genpath(pwd))
>> run_all_tests            % kết quả lưu ở test_results/
>> generateSampleWav        % tạo data/sample_chirp_echo.wav
```

## Phân công Tuần 1 và test tương ứng
| TV | Việc | Test |
|----|------|------|
| TV1 | chirp | TestChirp |
| TV2 | ghi âm, file WAV mẫu | TestDashboardIO (đọc WAV, kiểm tra chất lượng) |
| TV3 | lọc phối hợp (xcorr) | TestMatchedFilter |
| TV4 | ToF, d = c·Δt/2 | TestLocalization/distanceFormula |
| TV5 | Hilbert + CFAR | TestHilbertCFAR |
| TV6 | nội suy, đa mục tiêu | TestLocalization |
| TV7 | giao diện, Doppler | TestDoppler, dashboard |
| TV8 | kiểm thử, báo cáo, kho GitHub | run_all_tests, docs/ |

## Quy trình làm việc
1. `main` được bảo vệ, không push trực tiếp.
2. Tạo nhánh `tvX/<tên-module>`, viết module vào `src/`.
3. Sửa file `tests/Test<Module>.m` của mình, bỏ `requireFunction` khi module đã nộp.
4. Chạy `run_all_tests`, không được có FAIL.
5. Mở Pull Request, dán `summary_*.txt`; một thành viên review, TV8 merge.

"Hoàn thành" = test PASS + chạy trên dữ liệu mẫu + đã review/merge. Test SKIP = module chưa nộp (bình thường).
Chữ ký hàm trong các file test là đề xuất, chốt ở buổi họp đầu tuần.
