# EEC3610 제어시스템설계 — 텀 프로젝트 시작 코드(starter code)

## 파일 구성

| 파일 | 내용 |
|---|---|
| `project_config.m` | 공통 상수, 설계 요구사항, Task 4–6 시험 조건 (**수정 금지**) |
| `write_submission.m` | 제어기 제출 파일(`controller_submission.mat`) 저장 함수 (**수정 금지**) |
| `my_design_choices.m` | 설계 결정: 후보 극점·영점·이득, 선택 차수, $\rho$ 후보와 선택값, 추정기 배수 |
| `task2_identification.m` | Task 2 — 전달함수와 SSM 구성 |
| `task3_structure.m` | Task 3 — Controllability와 Observability (Task 2 함수 사용) |
| `task4_lqr.m` | Task 4 — LQR 설계 (Task 2, 3 함수 사용) |
| `task5_estimator.m` | Task 5 — Full-state estimator 설계 (Task 4 함수 사용) |
| `task6_closed_loop.m` | Task 6 — 제어기와 추정기의 결합 및 폐루프 검증 (Task 4, 5 함수 사용) |
| `task7_testbed.m` | Task 7 — 환자 이식 준비 (Task 2–5 함수 사용) |
| `run_tasks_starter.m` | `task2~7`의 함수를 불러 검증 값을 출력하고 보고서용 그림을 그리는 절(section) 스크립트 (선택 사용) |
| `data/` | 과제 데이터 |

과제 설명은 저장소 루트의 `README.md`(과제 명세서)에, 각 함수의 인자(argument)와 입출력(input/output) 형식은 함수 도움말에 있음. 도움말은 명령 창에서 `help task2_identification.build_candidate_tf`처럼 확인함. `% === TODO [Task X(y)] ===` 블록을 구현한 뒤 실행하면 해당 Task의 검증 값이 출력됨.

## 실행 환경

- MATLAB + Control System Toolbox (R2025b에서 검증함)
- 다른 Toolbox는 필요하지 않음

먼저 환경을 확인함. `starter_code/` 폴더를 MATLAB 현재 폴더로 둔 뒤 실행함:

```matlab
cfg = project_config();
f = load(fullfile(cfg.data_dir, 'id_frf.mat'));
numel(f.w_rad_s)        % 정상이면 24
```

## 작성 방법

함수 구현은 항상 `task2_identification.m` ~ `task7_testbed.m`의 `% === TODO [Task X(y)] ===` 블록에서 하고, 설계 결정은 `my_design_choices.m`의 TODO 블록에 입력함. 각 파일은 정적 메서드(static method)를 모은 클래스 파일이므로 함수는 `task4_lqr.design_lqr(model, rho)`처럼 `파일 이름.함수 이름` 형식으로 부름. Task 3–7은 `my_design_choices.m`에서 선택한 Task 2 모델을 설계 모델로 쓰고 앞 Task의 함수를 불러 쓰므로 Task 순서대로 완성함. 검증 실행은 다음 두 방법 중 편한 것을 사용함.

**(1) 명령 창에서 각 Task의 `main()` 실행**

```matlab
task2_identification.main()   % Task 2
task3_structure.main()        % Task 3 (Task 2 완성 필요)
task4_lqr.main()              % Task 4
task5_estimator.main()        % Task 5
task6_closed_loop.main()      % Task 6
task7_testbed.main()          % Task 7: controller_submission.mat 생성, 제어기 스펙 시트 출력
```

**(2) 절 스크립트(`run_tasks_starter.m`)에서 실행**

- 스크립트에는 함수 구현이 없으며, `task2~7`의 함수를 불러 검증 값을 출력하는 절과 보고서용 그림 절만 있음.
- 절마다 `Ctrl+Enter`로 실행함. 편집기에서 파일을 우클릭하고 "Open as Live Script"를 고르면 라이브 스크립트로 볼 수 있음.
- 함수 파일을 수정·저장하면 MATLAB이 자동으로 다시 읽으므로 재시작할 필요가 없음.
- 마지막의 "보고서용 그림" 절부터 보고서에 필요한 그림을 자유롭게 작성함.

## 제출

모든 Task를 한 번에 제출함.

- 완성한 `my_design_choices.m`과 `task2~7` 파일 6개 (필수)
- `task7_testbed.main()`으로 만든 `controller_submission.mat` (필수)
- 스크립트를 사용했다면 `run_tasks_starter.m` (선택)
- 보고서(PDF)와 그림 파일
