# Isaac Sim WebRTC 스트리밍 셋업

GPU 서버에서 Isaac Sim을 돌리고, 그 화면을 내 노트북에서 WebRTC로 실시간으로 보는 셋업.
**명령어를 "어디서" 치는지**가 헷갈리므로 모든 명령에 위치 태그를 붙였습니다.

## 명령어를 치는 3곳

| 태그 | 위치 | 들어가는 법 |
|------|------|-------------|
| **[local]** | 내 노트북 (WebRTC 뷰어) | 내 컴퓨터 터미널 |
| **[remote]** | GPU 서버 호스트 (도커 바깥) | `[local]$ ssh -p 2222 ciplab@r8.ciplab.kr` |
| **[remote-docker]** | 서버 위 컨테이너 안 (Isaac Sim 실행) | `[remote]$ docker exec -it dongyun_isaacsim_6 bash` |

프롬프트로 구분: `ciplab@r8:~$` = [remote], `root@r8:/workspace#` = [remote-docker].

### 고정값

| 항목 | 값 |
|------|-----|
| 도커 이미지 / 컨테이너 | `isaac-sim-dev-dongyun:6.0.0` / `dongyun_isaacsim_6` |
| Isaac Sim / 클라이언트 | **6.0.0** / **2.0.0** (반드시 일치) |
| GPU / 포트 | index **5** / signal `49100`, stream `47998` |
| 서버 Tailscale IP (`publicIp`) | `100.119.129.83` |

## 구조

```
 [local] 노트북            Tailscale         [remote] 서버 (r8)      --network=host   [remote-docker]
 WebRTC Client 2.0.0  ◀── 100.119.129.83 ──▶  tailscale + docker  ──── 네트워크 공유 ───▶  Isaac Sim 6.0.0 (GPU5)
                          :49100 :47998
```

**왜 Tailscale?** WebRTC는 클라이언트가 서버 IP에 직접 연결해야 하는데(SSH 포워딩으론 UDP가 안 뚫림),
서버가 방화벽 뒤에 있어 노트북에서 못 닿습니다. Tailscale이 둘을 같은 가상망으로 묶어 고정 IP로 직접 통신시켜 줍니다.
컨테이너는 `--network=host`라 호스트의 Tailscale을 그대로 공유 → 컨테이너엔 따로 설치 불필요.

---

## 처음 한 번만 (First-time setup)

이미 되어 있으면 [이후 사용법](#이후-사용법-매번)으로.

```bash
# 1) [remote] 서버 사양 점검 (GPU/드라이버/Docker/Toolkit) — 모두 PASS여야 함
[remote]$ cd /media/ssd1/users/dongyun/isaacsim-setup && bash 01_check_prerequisites.sh

# 2) [remote] NGC 로그인 — 베이스 이미지 다운로드 권한 (1회)
[remote]$ docker login nvcr.io          # Username: $oauthtoken / Password: <NGC API Key>

# 3) [remote] 이미지 빌드 — 첫 빌드는 ~15-20GB 다운로드로 오래 걸림
[remote]$ bash 02_build_image.sh
```

**4) Tailscale 설치 — [remote]·[local] 각각 1회** (두 기기를 같은 망에 넣어야 함)
```bash
# [remote] 서버 호스트
[remote]$ curl -fsSL https://tailscale.com/install.sh | sh
[remote]$ sudo tailscale up            # 출력 URL로 로그인 1회
[remote]$ tailscale ip -4              # 100.119.129.83 확인

# [local] 노트북: tailscale.com/download 앱 설치 후 같은 계정으로 로그인
[local]$ tailscale status              # 서버가 보이면 성공
```
> 서버 IP가 다르면 `03_run_container.sh`와 스트리밍 명령의 `publicIp=` 값을 실제 IP로 교체.

**5) [local] WebRTC 클라이언트 설치** — NVIDIA `WebRTC Streaming Client 2.0.0` (macOS는 aarch64).
서버 6.0.0과 버전이 안 맞으면 검은 화면 + ~15초마다 끊김.

---

## 이후 사용법 (매번)

```bash
# 1) [local] 연결 확인 (Tailscale은 상시 실행 중이라 보통 확인만)
[local]$ tailscale status

# 2) [remote] 컨테이너 상태 확인 후 재사용
[remote]$ docker ps -a | grep dongyun_isaacsim_6
#   Up      → 그대로 사용
#   Exited  → docker start dongyun_isaacsim_6
#   없음    → cd /media/ssd1/users/dongyun/isaacsim-setup && bash 03_run_container.sh

# 3) [remote-docker] 진입 후 스트리밍 시작 (tmux 안 권장: SSH 끊겨도 유지)
[remote]$ docker exec -it dongyun_isaacsim_6 bash
[remote-docker]# cd /isaac-sim && ./runheadless.sh \
    --/exts/omni.kit.livestream.app/primaryStream/publicIp=100.119.129.83 \
    --/exts/omni.kit.livestream.app/primaryStream/signalPort=49100 \
    --/exts/omni.kit.livestream.app/primaryStream/streamPort=47998
#   "app ready / loaded" 상태가 될 때까지 기다릴 것 (첫 실행은 셰이더 컴파일로 수 분)

# 4) [local] WebRTC Client 2.0.0 실행 → 주소 100.119.129.83 입력 → Connect
```

---

## Tailscale — 매번 셋업해야 하나?

**아니오.** 한 번 깔고 로그인하면 이후엔 그냥 켜져 있습니다.

| 질문 | 답 |
|------|-----|
| 매번 설치 / 로그인? | ❌ [remote]·[local] 각각 최초 1회뿐. 데몬이 부팅 시 자동 실행. |
| 매번 하는 것? | ✅ `tailscale status`로 연결 확인만. 안 보이면 앱 켜기 1번. |
| 재로그인은 언제? | 키 만료(기본 수개월) 또는 관리자가 만료를 켠 경우에만. |
| IP는 바뀌나? | 기기별 고정. 서버는 계속 `100.119.129.83`. |

---

## 종료 / 정리

```bash
[remote-docker]# Ctrl+C 또는 pkill -f runheadless   # 스트리밍만 종료 (컨테이너 유지)
[remote]$ docker stop dongyun_isaacsim_6            # 컨테이너 정지 (다음에 start로 재사용)
[remote]$ docker rm -f dongyun_isaacsim_6           # 완전 삭제 (재사용 안 할 때만!)
```
> ⚠️ `rm` 하면 컨테이너 내부 내용이 사라짐. 코드는 `/workspace`(호스트 마운트)라 안전하지만,
> 컨테이너 안에만 있던 건 삭제됨. 웬만하면 `stop`으로 두고 재사용.

## 트러블슈팅

| 증상 | 해결 |
|------|------|
| 검은 화면 + ~15초마다 끊김 | 버전 불일치. 서버 **6.0.0** ↔ 클라이언트 **2.0.0** 맞추기. |
| 시그널링도 안 붙음 | `tailscale status` 확인 / `publicIp`가 서버 Tailscale IP인지 / 스트림이 "ready"인지. |
| 포트 충돌 | `--network=host`라 포트가 하나뿐. 다른 스트림 먼저 종료(`pkill -f isaac-sim`). |
| 렌더 안 됨 | 컨테이너 안에서 `CUDA_VISIBLE_DEVICES` 쓰지 말 것. GPU는 `--gpus device=5`로 이미 고정. |
| `claude: command not found` | 새 이미지엔 PATH 내장. 옛 컨테이너면 `export PATH="$HOME/.local/bin:$PATH"`. |

## 파일

- `01_check_prerequisites.sh` — 서버 사양 점검 · `02_build_image.sh` — 이미지 빌드 · `03_run_container.sh` — 컨테이너 실행
- `Dockerfile` — 이미지 정의 (Isaac Sim 6.0.0 + Claude Code + 개발 도구)
