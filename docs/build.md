# Build & Reproduce

2026.12.16 사용 환경: Linux, VCS W-2024.09-SP1, UVM 1.2, Verdi W-2024.09-SP2. Make, Bash, Python 3가 필요합니다. VCS/Verdi 라이선스 및 환경 변수는 설치 환경에서 적법하게 설정되어 있어야 합니다. 원래 Makefile은 그대로 유지했습니다.

아래 명령은 각 작업 디렉토리에서 실행합니다. `bash -o pipefail -c`는 컴파일 실패가 `tee`로 가려지지 않도록 사용합니다. 생성되는 로그와 FSDB는 Git 추적 대상이 아닙니다.

## 1. Baseline

저장소 루트에서:

```bash
cd baseline
bash -o pipefail -c 'make run 2>&1 | tee compile.log'
bash -o pipefail -c 'make simv 2>&1 | tee simulation.log'
grep -E '\[SCB\] (PASS|FAIL) =|\[COV\] Overall =|UVM_(WARNING|ERROR|FATAL) *:' simulation.log
```

관측 결과: PASS=200000, FAIL=0, Overall=100.00%, UVM Warning/Error/Fatal=0. 랜덤 실행이므로 모든 실행에서 동일한 커버리지 수치를 보장하지 않습니다. 원래 실행은 명시적인 Seed 옵션을 사용하지 않았습니다.

```bash
make verdi
```

## 2. Enhanced Directed Tests

저장소 루트에서:

```bash
cd enhanced
bash -o pipefail -c 'make run 2>&1 | tee compile.log'
bash -o pipefail -c './build/simv +X0_TEST +UVM_VERBOSITY=UVM_HIGH 2>&1 | tee simulation_x0.log'
cp -p wave.fsdb wave_x0.fsdb
bash -o pipefail -c './build/simv +BOUNDARY_TEST +UVM_VERBOSITY=UVM_HIGH 2>&1 | tee simulation_boundary.log'
cp -p wave.fsdb wave_boundary.fsdb
grep -E '\[X0_RESULT\]|\[BOUNDARY_RESULT\]|\[SCB\] (PASS|FAIL) =|UVM_(WARNING|ERROR|FATAL) *:' simulation_x0.log simulation_boundary.log
```

예상 정상 판정: x0 6/6, Boundary 34/34, 두 실행 모두 UVM_WARNING/ERROR/FATAL=0.

```bash
verdi -dbdir build/simv.daidir -ssf wave_x0.fsdb &
# 또는
verdi -dbdir build/simv.daidir -ssf wave_boundary.fsdb &
```

`wave.fsdb`는 실행마다 덮어써지므로 위와 같이 이름을 분리합니다. `make clean`은 파형을 포함한 기존 산출물을 삭제하므로 보존 파일을 먼저 백업합니다.

## 3. Mutation Tests (Expected Failure)

저장소 루트에서 다음 명령으로 별도 작업본을 생성합니다. 스크립트는 정상 RTL을 수정하지 않으며, 생성 디렉토리가 이미 있으면 중단합니다.

```bash
python3 scripts/prepare_mutation.py MUT01_SLT_UNSIGNED
python3 scripts/prepare_mutation.py MUT02_SRA_LOGICAL
```

각 오류 주입 작업본에서 별도로 컴파일·실행합니다.

```bash
# 저장소 루트에서 실행
for mutant in MUT01_SLT_UNSIGNED MUT02_SRA_LOGICAL; do
  (
    cd "work/$mutant" || exit 1
    bash -o pipefail -c 'make run 2>&1 | tee compile.log' || exit 1
    # UVM_FATAL은 이 테스트에서 예상되는 결과입니다.
    bash -o pipefail -c './build/simv +BOUNDARY_TEST 2>&1 | tee simulation.log'
    grep -E '\[BOUNDARY_CHECK\].*FAIL|\[SCB_(ALU|WB|RD)\]|UVM_(ERROR|FATAL) *:' simulation.log
  )
done
```

컴파일 오류, 라이선스 연결 실패 또는 임의의 실행 중단은 Mutation 검출 성공이 아닙니다. 반드시 아래의 의도한 오류와 일치하는 Checker/Scoreboard 메시지를 확인합니다.

| Mutation | 검출 기대 TC | 기록된 결과 |
| --- | --- | --- |
| MUT01_SLT_UNSIGNED | TC21/22/26 | Error 12, Fatal 1 |
| MUT02_SRA_LOGICAL | TC12/18 | Error 8, Fatal 1 |

이 저장소용 생성 스크립트가 만든 소스는 12월 16일 실제 오류 주입 실행에 사용한 소스와 바이트 단위로 대조했습니다. 배포용 스크립트로 VCS를 다시 실행하지는 않았습니다. 오류 주입은 정상 RTL의 결함 수정이 아니라 검증 환경 평가입니다.
