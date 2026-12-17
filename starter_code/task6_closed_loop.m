classdef task6_closed_loop
    %TASK6_CLOSED_LOOP Task 6 — 제어기와 추정기의 결합 및 폐루프 검증.
    %
    %   아래의 `% === TODO [Task 6(x)] ===` 블록을 모두 구현한 뒤 명령 창에서
    %
    %       task6_closed_loop.main()
    %
    %   을 실행하면 Task 6 검증 값이 출력됨. Task 4, Task 5의 함수를 사용함.

    methods (Static)
        function out = build_augmented_matrix(model, K, L)
            %BUILD_AUGMENTED_MATRIX (x, x~) 좌표의 결합 시스템 행렬과 극점을 계산함.
            %
            %   A_aug = [A - B K, B K; 0, A - L C] (포화가 없는 선형 부분).
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       설계 모델.
            %   K : double (1×n)
            %       상태 피드백 이득.
            %   L : double (n×1)
            %       추정기 이득.
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       A_aug             결합 시스템 행렬 (2n×2n).
            %       poles             eig(A_aug) (2n×1).
            %       union_poles       [eig(A - B K); eig(A - L C)] (2n×1).
            %       match_error       poles와 union_poles를 일대일로 짝지었을 때 최대 거리.
            %       stable            모든 극점의 실수부가 음수이면 true.

            % === TODO [Task 6(a)] ===
            % 힌트: `zeros`, `eig`
            A = model.A; B = model.B; C = model.C;
            n = size(A, 1);
            % (x, x~) 좌표: dx/dt = (A - BK) x + BK x~,  dx~/dt = (A - LC) x~
            out.A_aug = [A - B*K, B*K; zeros(n), A - L*C];
            out.poles = eig(out.A_aug);
            out.union_poles = [eig(A - B*K); eig(A - L*C)];
            % 일대일 짝짓기: union 극점마다 아직 쓰지 않은 가장 가까운 A_aug 극점
            rem_ = out.poles;
            dist = zeros(2*n, 1);
            for i = 1:2*n
                [dist(i), j] = min(abs(rem_ - out.union_poles(i)));
                rem_(j) = Inf;
            end
            out.match_error = max(dist);
            out.stable = all(real(out.poles) < 0);
        end

        function out = simulate_output_feedback(model, K, L, scenario, cfg)
            %SIMULATE_OUTPUT_FEEDBACK 포화가 있는 출력 피드백 폐루프의 시간 응답을 계산함.
            %
            %   플랜트(SSM):  dx/dt = A x + B (u_actual + d),  y = C x,  y_m = y + v
            %   추정기:            dx^/dt = A x^ + B u_actual + L (y_m - C x^)
            %   제어 법칙:          u = -K x^,  u_actual = sat(u) (|u_actual| <= u_max)
            %   고정 간격 4차 Runge–Kutta(RK4) 적분을 사용하고, 포화는 매 적분 단계에서 적용함.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       플랜트이자 추정기 모델.
            %   K : double (1×n)
            %       상태 피드백 이득.
            %   L : double (n×1)
            %       추정기 이득.
            %   scenario : struct
            %       project_config().closed_loop.scenarios의 한 원소 (name, duration,
            %       initial_state, amplitude, onset, offset, noise_std, seed).
            %       x(0) = initial_state*ones(n,1), x^(0) = 0,
            %       d(t) = amplitude (onset <= t < offset).
            %   cfg : struct
            %       project_config()의 반환값. cfg.closed_loop.dt (적분 간격),
            %       cfg.sample_time (기록·잡음 갱신 간격), cfg.u_max를 사용함.
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       t           기록 시간 열벡터 [s], 0:sample_time:duration.
            %       y, y_m      출력과 측정 출력 [mV].
            %       u_req, u    요청 명령 u와 실제 명령 u_actual [mA].
            %       est_error   추정 오차 노름 ||x - x^||.
            %       E_y, E_u    ∫ y^2 dt, ∫ u_actual^2 dt.
            %       peak_u      max |u_actual|.
            %       sat_fraction  |u_req| >= u_max인 기록 시점의 비율.
            %   잡음 v는 RandStream('mt19937ar', 'Seed', scenario.seed)로 만든 정규 분포
            %   수열에 noise_std를 곱한 값이며, 기록 간격마다 갱신하고 그 사이에서는 유지함.

            % === TODO [Task 6(b)] ===
            % 힌트: 상태 [x; x^]를 한 벡터로 묶어 RK4를 직접 구현함.
            A = model.A; B = model.B; C = model.C;
            n = size(A, 1);
            dt = cfg.closed_loop.dt;
            Ts = cfg.sample_time;
            u_max = cfg.u_max;
            nsub = round(Ts / dt);                 % 기록 간격당 적분 단계 수
            t = (0:Ts:scenario.duration).';
            nrec = numel(t);

            stream = RandStream('mt19937ar', 'Seed', scenario.seed);
            v = scenario.noise_std * randn(stream, nrec, 1);      % 기록 간격마다 갱신, 사이에서는 유지

            dist = @(tt) scenario.amplitude * double(tt >= scenario.onset && tt < scenario.offset);
            sat = @(uu) min(max(uu, -u_max), u_max);
            % 결합 상태 z = [x; x^]
            %   dx/dt  = A x  + B (u_actual + d)
            %   dx^/dt = A x^ + B u_actual + L (y + v - C x^)
            f = @(tt, z, vk) [ ...
                A*z(1:n) + B*(sat(-K*z(n+1:end)) + dist(tt)); ...
                A*z(n+1:end) + B*sat(-K*z(n+1:end)) + L*(C*z(1:n) + vk - C*z(n+1:end))];

            z = [scenario.initial_state * ones(n, 1); zeros(n, 1)];
            y = zeros(nrec, 1); y_m = y; u_req = y; u = y; est_error = y;
            for k = 1:nrec
                % 기록 시점 값
                x = z(1:n); xh = z(n+1:end);
                y(k) = C*x;
                y_m(k) = y(k) + v(k);
                u_req(k) = -K*xh;
                u(k) = sat(u_req(k));
                est_error(k) = norm(x - xh);
                if k == nrec, break; end
                % 다음 기록 시점까지 RK4 (잡음 v(k)는 구간 동안 유지)
                for i = 1:nsub
                    tt = t(k) + (i-1)*dt;
                    k1 = f(tt,          z,              v(k));
                    k2 = f(tt + dt/2,   z + dt/2*k1,    v(k));
                    k3 = f(tt + dt/2,   z + dt/2*k2,    v(k));
                    k4 = f(tt + dt,     z + dt*k3,      v(k));
                    z = z + dt/6*(k1 + 2*k2 + 2*k3 + k4);
                end
            end
            out.t = t;
            out.y = y;
            out.y_m = y_m;
            out.u_req = u_req;
            out.u = u;
            out.est_error = est_error;
            out.E_y = trapz(t, y.^2);
            out.E_u = trapz(t, u.^2);
            out.peak_u = max(abs(u));
            out.sat_fraction = mean(abs(u_req) >= u_max);
        end

        function main()
            %MAIN Task 6 검증 값을 출력함.
            % --- Task 6(a): 결합 시스템 극점 확인
            cfg = project_config();
            choices = my_design_choices();
            model = task3_structure.realize_state_space(task2_identification.candidate_tfs(choices));
            [K, pc] = task4_lqr.design_lqr(model, choices.rho);
            est = task5_estimator.design_estimator(model, ...
                task5_estimator.scale_observer_poles(pc, choices.observer_factor));
            L = est.L;
            aug = task6_closed_loop.build_augmented_matrix(model, K, L);
            fprintf('[Task 6(a)] 극점 일치 오차 %.2e | 최대 실수부 %.3f | 안정 %d\n', ...
                aug.match_error, max(real(aug.poles)), aug.stable);

            % --- Task 6(b): 네 가지 상황의 응답
            for sc = cfg.closed_loop.scenarios
                r = task6_closed_loop.simulate_output_feedback(model, K, L, sc, cfg);
                fprintf('[Task 6(b)] %-12s E_y %.4g | E_u %.4g | peak |u| %6.2f | 포화 비율 %.3f | 최종 추정 오차 %.2e\n', ...
                    sc.name, r.E_y, r.E_u, r.peak_u, r.sat_fraction, r.est_error(end));
            end
        end
    end
end
