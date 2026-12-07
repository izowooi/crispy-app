# vendor

## winit 0.30.13

crates.io 의 `winit 0.30.13` 을 그대로 복사하고 아래만 바꿨습니다. 라이선스는 `winit/LICENSE` (Apache-2.0) 입니다.

- `src/platform_impl/macos/window_delegate.rs`: `set_blur` 가 아무 일도 하지 않습니다. 원본은 비공개 API `CGSSetWindowBackgroundBlurRadius`, `CGSMainConnectionID` 를 부릅니다.
- `src/platform_impl/macos/ffi.rs`: 위 두 함수의 선언을 지웠습니다.
- `docs/` (문서용 그림) 와 `Cargo.lock` 은 넣지 않았습니다.

이유: Apple 이 2026-11 심사에서 "non-public API `_CGSSetWindowBackgroundBlurRadius`" 로 빌드를 거절했습니다. DiskZ 는 창 흐림 효과를 쓰지 않으므로 동작은 같습니다.

winit 버전을 올릴 때는 새 버전을 다시 복사한 뒤 같은 두 곳을 고치고, `scripts/check-binary.sh` 로 비공개 API 가 남지 않았는지 확인합니다.
