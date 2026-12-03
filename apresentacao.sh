#!/bin/sh
# Abre o Laravel Rust em tela cheia com o terreno WebGPU rodando na NVIDIA (RTX 3050).
# Chrome inteiro na NVIDIA via PRIME offload + X11 (XWayland) + ANGLE/Vulkan.
# Wayland + Vulkan não funciona no Chrome (canvas branco); só --enable-unsafe-webgpu
# cai no SwiftShader (CPU) e trava a máquina. Perfil separado para as flags valerem
# mesmo com o Chrome normal aberto. Ver Runbook "Chrome na NVIDIA" no Obsidian.
export __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia __VK_LAYER_NV_optimus=NVIDIA_only
exec google-chrome \
  --user-data-dir="$HOME/.config/chrome-apresentacao" \
  --no-first-run --no-default-browser-check \
  --ozone-platform=x11 \
  --use-angle=vulkan \
  --enable-features=Vulkan,VulkanFromANGLE,DefaultANGLEVulkan \
  --enable-unsafe-webgpu \
  --start-fullscreen \
  "${1:-http://localhost:8000}"
