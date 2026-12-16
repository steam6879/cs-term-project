classdef task3_structure
    %TASK3_STRUCTURE Task 3 — Controllability와 Observability.
    %
    %   아래의 `% === TODO [Task 3(x)] ===` 블록을 모두 구현한 뒤 명령 창에서
    %
    %       task3_structure.main()
    %
    %   을 실행하면 Task 3 검증 값이 출력됨. 분석 모델은 Task 2에서 선택한 모델임.

    methods (Static)
        function model = realize_state_space(G)
            %REALIZE_STATE_SPACE 후보 전달함수를 modal form SSM으로 바꿈.
            %
            %   부분분수 전개 G(s) = sum r_j / (s - p_j)에서 실수 극점은 1×1 블록 p_j,
            %   복소 켤레 극점 쌍 sigma ± j omega는 2×2 블록 [sigma -omega; omega sigma]로 둠.
            %
            %   인자(Parameters)
            %   ----------------
            %   G : tf
            %       엄밀히 고유한 SISO 연속시간 전달함수. Task 3~7의 설계 모델은
            %       realize_state_space(task2_identification.candidate_tfs(choices))로 만듦.
            %
            %   반환값(Returns)
            %   ---------------
            %   model : struct
            %       A (n×n), B (n×1), C (1×n), D (= 0). 실수 행렬, 연속시간 [s].
            %       ss(model.A, model.B, model.C, model.D)의 전달함수는 G와 같아야 함.

            assert(~isempty(G), 'Task2:Choices', ...
                'my_design_choices.m의 TODO [Task 2(c)]를 채우십시오.');
            % === TODO [Task 3(a)] ===
            % 힌트: `tfdata`, `residue`, `blkdiag`
            [num, den] = tfdata(G, 'v');
            [r, p, k] = residue(num, den);        % G(s) = sum r_j/(s - p_j) + k
            assert(isempty(k) || all(abs(k) < 1e-12), 'Task3:Proper', ...
                'G는 엄밀히 고유(strictly proper)해야 함 (direct term k = 0).');
            tol = 1e-8;
            is_real = abs(imag(p)) <= tol * abs(p);
            % 실수 극점과 허수부가 양수인 복소 극점(켤레 쌍의 대표)만 골라 |p| 오름차순으로 배치
            idx = find(is_real | imag(p) > 0);
            [~, order_] = sort(abs(p(idx)));
            idx = idx(order_);
            A = []; B = []; C = [];
            for j = idx.'
                if is_real(j)
                    % 실수 극점: 1x1 블록, r/(s - p) = C (s - A)^(-1) B with B = 1, C = r
                    A = blkdiag(A, real(p(j)));
                    B = [B; 1];
                    C = [C, real(r(j))];
                else
                    % 복소 켤레 쌍 sigma +/- j*omega, 유수 r = a + j*b:
                    %   r/(s-p) + conj(r)/(s-conj(p)) = (2a(s - sigma) - 2b*omega) / ((s-sigma)^2 + omega^2)
                    % 블록 [sigma -omega; omega sigma], B = [1; 0]이면
                    %   C (sI - A)^(-1) B = (c1 (s - sigma) + c2 omega) / ((s-sigma)^2 + omega^2)
                    % 이므로 c1 = 2a, c2 = -2b.
                    sigma = real(p(j)); omega = imag(p(j));
                    a = real(r(j)); b = imag(r(j));
                    A = blkdiag(A, [sigma, -omega; omega, sigma]);
                    B = [B; 1; 0];
                    C = [C, 2*a, -2*b];
                end
            end
            assert(size(A, 1) == numel(p), 'Task3:Realize', ...
                '극점 분류 실패 (중복 극점 또는 켤레 쌍 불일치).');
            model.A = A;
            model.B = B;
            model.C = C;
            model.D = 0;
        end

        function out = compute_modes(model)
            %COMPUTE_MODES 개루프 극점, 영점, 서로 가장 가까운 극점–영점 쌍을 계산함.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       분석할 상태공간 모델.
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       poles     개루프 극점 (n×1) [rad/s]. det(sI - A) = 0의 근.
            %       zeros     영점 (m×1) [rad/s]. det([sI - A, -B; C, D]) = 0의 근.
            %                 영점이 없으면 zeros(0, 1).
            %       nearest   [극점, 영점] (1×2). 상대 간격 |p - z|/|p|가 가장 작은 쌍.
            %                 영점이 없으면 [NaN, NaN].
            %       min_gap   그 쌍의 상대 간격 |p - z|/|p|. 영점이 없으면 Inf.

            % === TODO [Task 3(b)] ===
            % 힌트: `eig`, `tzero`
            A = model.A; B = model.B; C = model.C; D = model.D;
            n = size(A, 1);
            % 극점: det(sI - A) = 0
            out.poles = eig(A);
            % 영점: det([sI - A, -B; C, D]) = det(s*E - M) = 0 의 generalized eigenvalue
            %   E = blkdiag(I, 0),  M = [A, B; -C, -D]
            E = blkdiag(eye(n), 0);
            M = [A, B; -C, -D];
            zr = eig(M, E);
            zr = zr(isfinite(zr) & abs(zr) < 1e8 * max(1, max(abs(out.poles))));
            [~, ord] = sort(abs(zr));
            out.zeros = reshape(zr(ord), [], 1);
            if isempty(out.zeros)
                out.zeros = zeros(0, 1);
                out.nearest = [NaN, NaN];
                out.min_gap = Inf;
                return
            end
            % 서로 가장 가까운 극점-영점 쌍 (상대 간격 |p - z|/|p|)
            gap = abs(out.poles - out.zeros.') ./ abs(out.poles);   % (n x m)
            [out.min_gap, k] = min(gap(:));
            [ip, iz] = ind2sub(size(gap), k);
            out.nearest = [out.poles(ip), out.zeros(iz)];
        end

        function out = compute_ctrb_obsv(model)
            %COMPUTE_CTRB_OBSV Controllability·observability 행렬과 그 determinant를 계산함.
            %
            %   인자(Parameters)
            %   ----------------
            %   model : struct (A, B, C, D)
            %       분석할 단일 입력·단일 출력 상태공간 모델.
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       n          모델 차수.
            %       Wc         controllability matrix [B, AB, ..., A^(n-1)B] (n×n).
            %       Wo         observability matrix [C; CA; ...; CA^(n-1)] (n×n).
            %       det_ctrb   det(Wc).
            %       det_obsv   det(Wo).

            % === TODO [Task 3(c)] ===
            % 힌트: `ctrb`, `obsv`, `det`
            out.n = size(model.A, 1);
            out.Wc = ctrb(model.A, model.B);      % [B, AB, ..., A^(n-1) B]
            out.Wo = obsv(model.A, model.C);      % [C; CA; ...; C A^(n-1)]
            out.det_ctrb = det(out.Wc);
            out.det_obsv = det(out.Wo);
        end

        function summary = sweep_cancellation(candidate, gaps)
            %SWEEP_CANCELLATION 영점을 가장 가까운 극점 쪽으로 옮기며 K, L의 크기 변화를 계산함.
            %
            %   candidate의 영점 중 극점과 가장 가까운 영점 z0 하나만 그 극점 p 쪽으로
            %   z = p + (z0 - p) * gap / gap0 (gap0: 원래 상대 간격)으로 옮기고, 나머지
            %   극점·영점과 저주파 이득은 그대로 둠. gap마다 다음을 계산함.
            %     1) build_candidate_tf와 realize_state_space로 modal form SSM (A, B, C)을 만들고,
            %        같은 전달함수를 갖는 전치 SSM (A', C', B')도 만듦.
            %     2) 목표 극점 = 개루프 극점의 실수부만 1.2배 한 값 (허수부 유지).
            %     3) 두 SSM 각각에서 det[sI - (A - B K)] = 0과 det[sI - (A - L C)] = 0의
            %        근이 목표 극점이 되도록 K, L을 따로 구함.
            %
            %   인자(Parameters)
            %   ----------------
            %   candidate : struct
            %       my_design_choices()의 candidates 중 하나 (poles, zeros, dc_gain).
            %       영점이 1개 이상 있어야 함.
            %   gaps : double 벡터 (각 원소 > 0)
            %       시험할 상대 간격 |p - z|/|p|.
            %
            %   반환값(Returns)
            %   ---------------
            %   summary : table (행 = gap)
            %       gap, zero (옮긴 영점 [rad/s]),
            %       K_norm, L_norm, det_ctrb, det_obsv       modal form SSM (A, B, C)의 값,
            %       K_norm_T, L_norm_T, det_ctrb_T, det_obsv_T  전치 SSM (A', C', B')의 값.
            %       K_norm = norm(K), L_norm = norm(L).

            % === TODO [Task 3(d)] ===
            % 힌트: `place`, L = place(A', C', p)'
            P = candidate.poles(:);
            Z = candidate.zeros(:);
            assert(~isempty(Z), 'Task3:NoZero', 'candidate에 영점이 있어야 함.');
            % 극점과 가장 가까운 영점 z0와 그 극점 p0, 원래 상대 간격 gap0
            G0 = abs(P - Z.') ./ abs(P);
            [gap0, k] = min(G0(:));
            [ip, iz] = ind2sub(size(G0), k);
            p0 = P(ip); z0 = Z(iz);
            assert(abs(imag(p0)) < 1e-9 * abs(p0), 'Task3:ComplexPair', ...
                '가장 가까운 극점이 복소수이면 실수 영점 하나만 옮길 수 없음.');
            p0 = real(p0);

            gaps = gaps(:);
            ng = numel(gaps);
            zero_ = zeros(ng, 1);
            K_norm = zeros(ng, 1); L_norm = K_norm; det_ctrb = K_norm; det_obsv = K_norm;
            K_norm_T = K_norm; L_norm_T = K_norm; det_ctrb_T = K_norm; det_obsv_T = K_norm;
            for i = 1:ng
                % 1) 영점 하나만 극점 쪽으로 옮겨 modal form SSM과 전치 SSM 구성
                Zi = Z;
                Zi(iz) = p0 + (z0 - p0) * gaps(i) / gap0;
                zero_(i) = Zi(iz);
                Gi = task2_identification.build_candidate_tf(P, Zi, candidate.dc_gain);
                m = task3_structure.realize_state_space(Gi);
                mT = struct('A', m.A.', 'B', m.C.', 'C', m.B.', 'D', m.D);
                % 2) 목표 극점: 개루프 극점의 실수부만 1.2배
                pol = eig(m.A);
                target = 1.2 * real(pol) + 1j * imag(pol);
                % 3) 두 SSM에서 det[sI-(A-BK)] = 0, det[sI-(A-LC)] = 0의 근이 target이 되도록 K, L 계산
                res = zeros(2, 4);
                models = {m, mT};
                for q = 1:2
                    mm = models{q};
                    Kc = place(mm.A, mm.B, target);
                    Lc = place(mm.A.', mm.C.', target).';
                    r_ = task3_structure.compute_ctrb_obsv(mm);
                    res(q, :) = [norm(Kc), norm(Lc), r_.det_ctrb, r_.det_obsv];
                end
                K_norm(i) = res(1,1); L_norm(i) = res(1,2); det_ctrb(i) = res(1,3); det_obsv(i) = res(1,4);
                K_norm_T(i) = res(2,1); L_norm_T(i) = res(2,2); det_ctrb_T(i) = res(2,3); det_obsv_T(i) = res(2,4);
            end
            gap = gaps;
            zero = zero_;
            summary = table(gap, zero, K_norm, L_norm, det_ctrb, det_obsv, ...
                K_norm_T, L_norm_T, det_ctrb_T, det_obsv_T);

        end

        function main()
            %MAIN Task 3 검증 값을 출력함.
            % --- Task 3(a): SSM과 전달함수 일치 확인
            cfg = project_config();
            choices = my_design_choices();
            G_sel = task2_identification.candidate_tfs(choices);
            model = task3_structure.realize_state_space(G_sel);
            w = logspace(0, 3, 50);
            H_ss = squeeze(freqresp(ss(model.A, model.B, model.C, model.D), w));
            H_tf = squeeze(freqresp(G_sel, w));
            fprintf('[Task 3(a)] n = %d | SSM과 전달함수의 주파수응답 상대오차 %.2e\n', ...
                size(model.A, 1), norm(H_ss - H_tf)/norm(H_tf));

            % --- Task 3(b): 개루프 극점과 영점
            modes = task3_structure.compute_modes(model);
            fprintf('[Task 3(b)] 극점, det(sI - A) = 0:\n'); disp(modes.poles.');
            fprintf('[Task 3(b)] 영점:\n'); disp(modes.zeros.');
            fprintf('[Task 3(b)] 가장 가까운 극점–영점 쌍 %s / %s, 상대 간격 %.4f\n', ...
                num2str(modes.nearest(1)), num2str(modes.nearest(2)), modes.min_gap);

            % --- Task 3(c): controllability·observability 행렬의 determinant
            r = task3_structure.compute_ctrb_obsv(model);
            fprintf('[Task 3(c)] det(Wc) = %.4e | det(Wo) = %.4e\n', r.det_ctrb, r.det_obsv);

            % --- Task 3(d): 극점–영점 근접 상쇄 시험
            c = choices.candidates(arrayfun(@(x) numel(x.poles), choices.candidates) == choices.selected_order);
            if isempty(c(1).zeros)
                fprintf('[Task 3(d)] 선택한 모델에 영점이 없어 시험을 건너뜀.\n');
            else
                disp(task3_structure.sweep_cancellation(c(1), cfg.cancellation_gaps));
            end
        end
    end
end
