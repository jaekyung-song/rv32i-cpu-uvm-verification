# Verification Record

**실행일:** 2026.12.16 · **Simulator:** VCS W-2024.09-SP1 · **UVM:** 1.2

## 1. Baseline Random Verification

원본 UVM을 수정하지 않고 독립 폴더에서 `make run`, `make simv`를 실행했습니다. Scoreboard PASS 200,000 / FAIL 0, UVM Warning/Error/Fatal 0, Overall 100.00%를 확인했습니다. 19종 명령어 각각의 실제 실행 횟수는 [CSV](../results/baseline/instruction-counts.csv), Coverage는 [CSV](../results/baseline/functional-coverage.csv)에 기록했습니다.

| Coverage 항목 | 조합 수 | 결과 |
| --- | ---: | ---: |
| R-Type / I-Type 명령어 | 10 / 9 | 100% |
| R-Type × rs1, rs2, rd (각각) | 각 320 | 100% |
| R-Type × rs1 × rs2 | 10,240 | 100% |
| I-Type × rs1, rd (각각) | 각 288 | 100% |
| R-Type Shift 명령어 × Shift Amount | 96 | 100% |
| I-Type Shift 명령어 × Shift Amount | 96 | 100% |
| I-Type Immediate 영역 | 3 | 100% |

Baseline 로그 전체의 200,000개 Sequence/Monitor/Scoreboard 명령어 종류 및 코드를 순서대로 대조했습니다. 모든 행이 일치했으며 이는 오프라인 로그 검사입니다. 원본 Scoreboard의 구조 자체는 그대로입니다.

[로그 발췌](../results/baseline/simulation-excerpt.txt) · [대조 결과](../results/baseline/log-audit.txt)

### 대표 파형과 Scoreboard 근거

| Instruction | Input | Expected / Actual | Monitor 수집 시점 (ps) |
| --- | --- | --- | ---: |
| ADD x2,x28,x27 | 0x0BBDFCCD + 0xA5DC5152 | 0xB19A4E1F | 446,000 |
| SRLI x17,x20,16 | 0x7F6FDE55 >> 16 | 0x00007F6F | 686,000 |
| ADDI x4,x27,-1380 | 0x319BBBF3 + 0xFFFFFA9C | 0x319BB68F | 206,000 |
| SRAI x31,x11,31 | signed(0xB5827F9A) >>> 31 | 0xFFFFFFFF | 59,456,000 |

파형: [ADD](waveforms/add.png) / [SRLI](waveforms/srli.png) / [ADDI](waveforms/addi.png) / [SRAI](waveforms/srai.png). 파형 내 축약된 값은 원본 로그의 전체 값과 함께 해석합니다.

## 2. x0 Directed Verification

기존 `rd_data`의 x0 처리 방식이 실제 읽기 경로를 보증하지 못하므로, 전용 Checker에서 `rf_rd1`과 `rf_rd2`를 확인하고 쓰기 시도 이후 다른 목적 레지스터에 저장된 결과를 비교합니다.

| TC | Instruction | ALU result | rd_data | Result |
| --- | --- | --- | --- | --- |
| 01 | ADDI x0,x0,1 | 00000001 | 00000000 | PASS |
| 02 | ADDI x5,x0,0 | 00000000 | 00000000 | PASS |
| 03 | ADD x0,x1,x2 | 23456789 | 00000000 | PASS |
| 04 | ADD x6,x0,x0 | 00000000 | 00000000 | PASS |
| 05 | ADD x7,x1,x0 | 12345678 | 12345678 | PASS |
| 06 | ADDI x8,x0,-1 | FFFFFFFF | FFFFFFFF | PASS |

TC03(236,000ps)에서 쓰기 시도 이후 TC04(266,000ps)의 두 읽기 경로가 0임을 확인했습니다. rd=x0인 행의 `rd_data` 자체는 원본 TB에서 0으로 처리된 값이므로 독립적인 물리 레지스터 관측값으로 해석하지 않습니다. x0은 별도 저장공간을 갖지 않는 RTL 구조입니다.

[주석 파형](waveforms/x0-annotated.svg) · [원본 파형](waveforms/x0.png) · [로그 발췌](../results/directed/x0-simulation-excerpt.txt) · [TC별 CSV](../results/directed/x0-cases.csv)

## 3. Boundary Directed Verification

34개 Directed Test에서 고정된 명령어 인코딩, 피연산자, write-enable, ALU 결과, Write Back 및 최종 rd 값의 일치를 확인합니다. 19종 명령어가 모두 실행됐습니다.

| Category | PASS |
| --- | ---: |
| ADD/SUB/ADDI | 7/7 |
| R-Type Shift | 6/6 |
| I-Type Shift | 7/7 |
| SLT/SLTU/SLTI/SLTIU | 8/8 |
| Logical | 6/6 |

대표 예시: 0x7FFFFFFF + 1 → 0x80000000, 0xFFFFFFFF + 1 → 0, Immediate -2048 및 +2047, Shift 31 및 Shift 32의 하위 5비트 처리. TC21 SLT와 TC23 SLTU는 동일한 피연산자에 대해 각각 1과 0을 출력했습니다.

[주석 파형](waveforms/signed-unsigned-annotated.svg) · [원본 파형](waveforms/signed-unsigned.png) · [로그 발췌](../results/directed/boundary-simulation-excerpt.txt) · [TC별 CSV](../results/directed/boundary-cases.csv)

## 4. Mutation Verification

정상 RTL의 Enhanced Boundary Test 34/34 PASS를 대조군으로 사용했습니다. 별도의 소스 복사본에 단일 변경을 가하고 동일 Boundary Test를 실행했습니다.

| Mutation | Case | Expected | Actual |
| --- | --- | --- | --- |
| MUT01 SLT unsigned | TC21 SLT | 00000001 | 00000000 |
| MUT01 SLT unsigned | TC22 SLT | 00000000 | 00000001 |
| MUT01 SLT unsigned | TC26 SLTI | 00000000 | 00000001 |
| MUT02 SRA logical | TC12 SRA | FFFFFFFF | 00000001 |
| MUT02 SRA logical | TC18 SRAI | FFFFFFFF | 00000001 |

MUT01에서는 3개 실패 TC마다 Boundary Checker 1건 및 기존 Scoreboard ALU/WB/RD 3건으로 총 UVM_ERROR 12건, MUT02에서는 2개 실패 TC로 UVM_ERROR 8건이 발생했습니다. 각 실행은 최종 UVM_FATAL 1건으로 종료됐습니다. 2/2 선정 Mutation 검출 성공이며 정상 RTL의 실패로 합산하지 않습니다. 부호 해석이 바뀌어도 결과가 동일한 TC에서는 오류가 관측되지 않는 것이 정상입니다 (예: MUT01 TC25는 두 해석에서 모두 참).

[MUT01 로그](../results/mutation/mut01-simulation-excerpt.txt) · [MUT02 로그](../results/mutation/mut02-simulation-excerpt.txt)

## 5. 결과 해석

정상 RTL은 총 200,040개의 검사 대상 Transaction을 세 번의 실행에서 통과했습니다. Mutation 테스트는 각 34개를 별도로 실행했습니다. Coverage 100% 및 Mutation 2/2는 지정된 범위에 한정되며 전체 ISA 적합성 또는 모든 결함 검출을 뜻하지 않습니다. 다중 Seed Regression 및 RTL Code Coverage, FPGA 실물 재검증은 생략했습니다.
