# Moto G5s (montana): LineageOS 22.2 / Android 15

Fork de `JarlPenguin/android_device_motorola_montana`. A branch `lineage-22.2`
parte da `lineage-18.1` oficial da LineageOS (commit `a81d123`), com a
`android_device_motorola_msm8937-common` absorvida numa tree só.

| | |
|---|---|
| SoC / GPU | MSM8937 (Snapdragon 430) / Adreno 505 |
| Kernel | 4.9.337 com backports de eBPF (o 18.1 usava 3.18) |
| Partições | dinâmicas (retrofit): `system` + `oem` viram `super` |
| HALs | Treble, `hardware/qcom-caf/msm8953` |
| Blobs | montana + deen_sprout, camada comum da tree 22.2 do sanders |

**Estado: ainda não foi compilada como ROM completa nem ligada num aparelho.**

## Compilar

1. Sincronize a LineageOS 22.2 e copie `local_manifests/montana.xml` desta
   tree para `.repo/local_manifests/`.
   Rode `repo sync` de novo.
2. Coloque esta tree em `device/motorola/montana`.
3. Aplique o patch do kernel:
   `git -C kernel/motorola/msm8953 am "$PWD/device/motorola/montana/patches/kernel/0001-ARM64-montana-bring-up-for-Android-15.patch"`
   (a partir da raiz do código-fonte)
4. Gere a vendor tree: `cd device/motorola/montana && ./tools/fetch-blobs.sh`
5. `source build/envsetup.sh && breakfast montana && brunch montana`

## Antes de instalar

- Faça backup de `persist`, `modemst1`, `modemst2`, `fsg` e `hw`. Perder esses
  dados pode custar o IMEI.
- O firmware precisa ser o da stock Oreo 8.1.
- Com o celular no recovery, rode `tools/check-partitions.sh` (só leitura). Se
  algo der `FAIL`, não instale: os tamanhos do `BoardConfig.mk` precisam mudar.
- Instale primeiro o recovery desta build. O TWRP/OrangeFox antigo não monta
  partições dinâmicas.
- É preciso formatar `/data`. A `oem` e a `system` são regravadas; para voltar ao
  18.1, reinstale a stock antes.

## Pontos em aberto

- **Recovery:** a partição tem 16,1 MiB e a do sanders tem 20,1 MiB. Se a build
  acusar imagem grande demais, use `BOARD_KERNEL_LZ4C_DT := true`, tire o
  `fastbootd` do `device.mk` ou enxugue o `montana_recovery_defconfig`.
- **Sem criptografia de `/data`.** O 18.1 usava FDE, que o Android 15 não tem
  mais. A FBE depende de validar o ICE do MSM8937 neste kernel.
- **RIL:** usa sempre `qcrild`, como as trees oficiais do MSM8937.
- **Mantenha a SELinux em permissive no primeiro boot** para juntar os denials:
  `BOARD_KERNEL_CMDLINE += androidboot.selinux=permissive`.

## Créditos

LineageOS (Bruno Martins e demais autores das trees montana/msm8937-common e
mithorium), JarlPenguin, mthlma, wiktorek140 (port do kernel 4.9 para o montana)
e Sanders-Revived (kernel eBPF e tree 22.2 do sanders).
