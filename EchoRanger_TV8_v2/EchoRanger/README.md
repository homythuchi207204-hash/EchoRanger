# EchoRanger – Software Sonar (đo khoảng cách bằng sóng âm, ToF)

Chirp 5–15 kHz → phát/thu (fs = 48 kHz) → lọc thông dải → lọc phối hợp (nén xung) → đường bao Hilbert + CFAR → nội suy parabol → d = c·Δt/2.

```
app/           pipeline, hàm dùng chung, dashboard v2
src/           module của từng thành viên (mỗi TV một file/hàm)
tests/         EchoRangerTestBase.m + Test*.m
data/          WAV mẫu, chirp.mat
docs/          kế hoạch kiểm thử, báo cáo tuần, bang_theo_doi_sai_so.csv
test_results/  junit_*.xml, summary_*.txt – không commit
run_all_tests.m
run_everything.m
```

## Chạy (MATLAB R2021a+, Signal Processing Toolbox)
```matlab
>> cd EchoRanger
>> addpath(genpath(pwd))
>> run_everything                                  % CHẠY TẤT CẢ: mọi test của mọi module + bảng sai số + tổng hợp theo thành viên
>> run_all_tests                                   % chỉ unit test (nhanh hơn)
>> app = EchoRangerDashboard;                      % dashboard v2
>> T = er_errorTable(er_config, 'docs/bang_theo_doi_sai_so.csv');   % bảng theo dõi sai số
```

## run_everything
Một lệnh chạy tất cả, kết quả ở `test_results/tong_hop_<thời gian>.csv|.md` (bảng theo thành viên, dán vào báo cáo) và `docs/bang_theo_doi_sai_so.csv`.
```matlab
>> run_everything                                   % test của cả nhóm trong thư mục này
>> run_everything('Extra', {'D:\radar_work'})        % gom thêm test/module ở thư mục khác (ví dụ kho của TV3)
>> run_everything('ErrorTable', false)              % bỏ bước bảng sai số
>> run_everything('Dashboard', true)                % cuối cùng mở dashboard với WAV mẫu
```
Nó tìm mọi file tên bắt đầu/kết thúc bằng `test` (kể cả `test_bandpass.m`, `test_matched_filter.m`, `test_simulate_echo.m` của các bạn). File kiểu matlab.unittest chạy bằng TestRunner; file dạng hàm/script thường chạy trực tiếp (không lỗi = PASS).

## Dashboard
- **v1 (Tuần 2):** nạp WAV (hoặc "Tạo và nạp tín hiệu mẫu") → tab *Lọc thông dải* (tín hiệu thu và sau lọc), tab *Nén xung + CFAR* (đường bao, ngưỡng, đỉnh, khoảng cách).
- **v2 (Tuần 3):** tab *streaming*: nhập khoảng cách đầu, vận tốc, SNR → *Bắt đầu*. Mỗi khung dài PRI = 40 ms đi qua đúng pipeline; hiện khoảng cách và vận tốc theo thời gian, so với đáp án mô phỏng. Vật dội lại ở 0,5 m và 4,5 m nên vận tốc đổi dấu.

## Cắm module thật của thành viên
Pipeline mặc định dùng bản tham chiếu `er_ref_*`. Khi module của bạn đã có trong `src/`:
1. Mở `app/er_teamHooks.m`, bỏ dấu `%` ở dòng của khâu mình và sửa đúng cách gọi hàm.
2. `run_all_tests`: ca tương ứng trong `TestTeamModules` chuyển từ SKIP sang PASS (hoặc báo lỗi để sửa).
3. Dashboard: `app.setConfig(er_config('hooks', er_teamHooks))`.

Quy ước đầu ra bộ lọc phối hợp: dài bằng tín hiệu vào, echo trễ D mẫu cho đỉnh tại mẫu D+1.

## Phân công và test
| TV | Việc | Test |
|----|------|------|
| TV1 | chirp (`taoChirp`) | TestTeamModules (hook `chirp`) |
| TV2 | thu/mô phỏng, WAV mẫu | TestDashboardIO |
| TV3 | lọc thông dải FIR | TestTeamModules (hook `bandpass`) |
| TV4 | lọc phối hợp FFT | TestTeamModules (hook `matchedFilter`) |
| TV5 | Hilbert + CFAR | TestTeamModules (hooks `envelope`, `detectPeaks`) |
| TV6 | nội suy, khoảng cách | TestPipeline |
| TV7 | chuỗi xung, Doppler | TestTeamModules (hook `velocity`) |
| TV8 | kiểm thử, dashboard, báo cáo | TestPipeline, TestDashboardStream, run_all_tests |

## Quy trình GitHub
1. `main` được bảo vệ, không push trực tiếp. 2. Nhánh `tvX/<tên-module>`. 3. Module vào `src/`, test của mình trong `tests/`.
4. `run_all_tests`, không có FAIL. 5. Pull Request kèm `summary_*.txt`; một người review, TV8 merge.

## Ghi chú kỹ thuật
- CFAR mặc định là **SO-CFAR** (`cfg.cfarMode = 'SO'`) để không bị che khi có hai mục tiêu gần nhau; đổi sang **CA-CFAR** như mô tả Tuần 1 của TV5 bằng `er_config('cfarMode', 'CA')`.
- Vận tốc trong dashboard v2 mặc định lấy từ hệ số góc của chuỗi khoảng cách (10 khung gần nhất = 0,4 s). Khi TV7 nộp module Doppler thì cắm vào `hooks.velocity` trong `app/er_teamHooks.m`.
- Cửa sổ 10 khung chỉ đúng khi vật không đổi chiều trong cửa sổ: ngay sau lúc dội lại ở 0,5 m / 4,5 m, vận tốc hiển thị tạm thời sai trong tối đa 0,4 s.

