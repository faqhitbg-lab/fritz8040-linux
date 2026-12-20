.syntax unified
.arm
.section .text
.global _start

.equ UART0_BASE,   0x01C20000
.equ UART0_THR,    0x00
.equ UART0_LSR,    0x14

.equ SYS_BASE,     0x01C40000
.equ PSC_MDSTAT,   0x01C41800
.equ GPIO_BASE,    0x01C67000
.equ VENC_BASE,    0x01C72400
.equ OSD_BASE,     0x01C72600
.equ MDIO_BASE,    0x01C84000

_start:
    /* Забраняваме прекъсванията, не пипаме хардуерните настройки на EVA */
    mrs r0, cpsr
    orr r0, r0, #0xC0
    msr cpsr_c, r0

    adr r0, str_banner
    bl print_str

    /* 1. SYSTEM CONTROL (PINMUX0, PINMUX1, VDD3P3V_PWDN) */
    adr r0, str_sys
    bl print_str

    ldr r4, =SYS_BASE
    adr r0, str_pm0
    ldr r1, [r4, #0x00]
    bl print_reg

    adr r0, str_pm1
    ldr r1, [r4, #0x04]
    bl print_reg

    adr r0, str_vdd
    ldr r1, [r4, #0x48]
    bl print_reg

    /* 2. PSC MDSTAT0 .. MDSTAT40 (активни модули) */
    adr r0, str_psc
    bl print_str

    ldr r4, =PSC_MDSTAT
    mov r5, #0
psc_loop:
    mov r0, r5
    bl print_hex8
    mov r0, #':'
    bl putc
    ldr r0, [r4, r5, lsl #2]
    bl print_hex32
    mov r0, #' '
    bl putc

    add r5, r5, #1
    and r1, r5, #3
    cmp r1, #0
    bne psc_next
    adr r0, str_nl
    bl print_str
psc_next:
    cmp r5, #41
    blt psc_loop

    adr r0, str_nl
    bl print_str

    /* 3. GPIO BANKS (01, 23, 45) */
    adr r0, str_gpio
    bl print_str

    ldr r4, =GPIO_BASE
    /* Bank 0/1 */
    adr r0, str_g01_dir
    ldr r1, [r4, #0x10]
    bl print_reg
    adr r0, str_g01_out
    ldr r1, [r4, #0x14]
    bl print_reg
    adr r0, str_g01_in
    ldr r1, [r4, #0x20]
    bl print_reg

    /* Bank 2/3 */
    adr r0, str_g23_dir
    ldr r1, [r4, #0x38]
    bl print_reg
    adr r0, str_g23_out
    ldr r1, [r4, #0x3C]
    bl print_reg
    adr r0, str_g23_in
    ldr r1, [r4, #0x48]
    bl print_reg

    /* Bank 4/5 */
    adr r0, str_g45_dir
    ldr r1, [r4, #0x60]
    bl print_reg
    adr r0, str_g45_out
    ldr r1, [r4, #0x64]
    bl print_reg
    adr r0, str_g45_in
    ldr r1, [r4, #0x70]
    bl print_reg

    /* 4. VPBE / OSD / VENC (Видео изход и Framebuffer адрес) */
    adr r0, str_vpbe
    bl print_str

    ldr r4, =OSD_BASE
    adr r0, str_osd_mode
    ldr r1, [r4, #0x00]
    bl print_reg
    adr r0, str_osd_vid0
    ldr r1, [r4, #0x04]
    bl print_reg
    adr r0, str_osd_osd0
    ldr r1, [r4, #0x08]
    bl print_reg
    adr r0, str_osd_addr
    ldr r1, [r4, #0x2C]
    bl print_reg

    ldr r4, =VENC_BASE
    adr r0, str_venc_vmod
    ldr r1, [r4, #0x00]
    bl print_reg
    adr r0, str_venc_dactst
    ldr r1, [r4, #0xC4]
    bl print_reg

    /* 5. MDIO PHY SCAN (проверява дали MDIO е активен и на кой адрес е ADM7001) */
    adr r0, str_mdio
    bl print_str

    ldr r4, =MDIO_BASE
    adr r0, str_mdio_ctrl
    ldr r1, [r4, #0x04]
    bl print_reg
    adr r0, str_mdio_alive
    ldr r1, [r4, #0x08]
    bl print_reg
    adr r0, str_mdio_link
    ldr r1, [r4, #0x0C]
    bl print_reg

    adr r0, str_done
    bl print_str

halt_loop:
    wfi
    b halt_loop

/* --- Помощни функции --- */
print_reg:
    push {r4, lr}
    mov r4, r1
    bl print_str
    mov r0, r4
    bl print_hex32
    adr r0, str_nl
    bl print_str
    pop {r4, pc}

print_str:
    push {r4, lr}
    mov r4, r0
1:
    ldrb r0, [r4], #1
    cmp r0, #0
    beq 2f
    bl putc
    b 1b
2:
    pop {r4, pc}

print_hex32:
    push {r4, r5, lr}
    mov r4, r0
    mov r5, #28
1:
    mov r0, r4, lsr r5
    and r0, r0, #0x0F
    cmp r0, #10
    addlt r0, r0, #'0'
    addge r0, r0, #('A' - 10)
    bl putc
    subs r5, r5, #4
    bge 1b
    pop {r4, r5, pc}

print_hex8:
    push {r4, lr}
    mov r4, r0
    mov r0, r4, lsr #4
    and r0, r0, #0x0F
    cmp r0, #10
    addlt r0, r0, #'0'
    addge r0, r0, #('A' - 10)
    bl putc
    and r0, r4, #0x0F
    cmp r0, #10
    addlt r0, r0, #'0'
    addge r0, r0, #('A' - 10)
    bl putc
    pop {r4, pc}

putc:
    ldr r2, =UART0_BASE
1:
    ldr r3, [r2, #UART0_LSR]
    tst r3, #0x20
    beq 1b
    str r0, [r2, #UART0_THR]
    bx lr

/* --- Текстови етикети --- */
str_banner:     .asciz "\r\n=== DM6444 HARDWARE REGISTER DUMP ===\r\n"
str_sys:        .asciz "\r\n[SYSCTRL]\r\n"
str_pm0:        .asciz "PINMUX0      = 0x"
str_pm1:        .asciz "PINMUX1      = 0x"
str_vdd:        .asciz "VDD3P3V_PWDN = 0x"
str_psc:        .asciz "\r\n[PSC MDSTAT 00..40]\r\n"
str_gpio:       .asciz "\r\n[GPIO]\r\n"
str_g01_dir:    .asciz "GPIO01_DIR   = 0x"
str_g01_out:    .asciz "GPIO01_OUT   = 0x"
str_g01_in:     .asciz "GPIO01_IN    = 0x"
str_g23_dir:    .asciz "GPIO23_DIR   = 0x"
str_g23_out:    .asciz "GPIO23_OUT   = 0x"
str_g23_in:     .asciz "GPIO23_IN    = 0x"
str_g45_dir:    .asciz "GPIO45_DIR   = 0x"
str_g45_out:    .asciz "GPIO45_OUT   = 0x"
str_g45_in:     .asciz "GPIO45_IN    = 0x"
str_vpbe:       .asciz "\r\n[VPBE / OSD / VENC]\r\n"
str_osd_mode:   .asciz "OSD_MODE     = 0x"
str_osd_vid0:   .asciz "OSD_VIDWINMD = 0x"
str_osd_osd0:   .asciz "OSD_OSDWIN0MD= 0x"
str_osd_addr:   .asciz "OSD_OSD0ADDR = 0x"
str_venc_vmod:  .asciz "VENC_VMOD    = 0x"
str_venc_dactst:.asciz "VENC_DACTST  = 0x"
str_mdio:       .asciz "\r\n[MDIO]\r\n"
str_mdio_ctrl:  .asciz "MDIO_CONTROL = 0x"
str_mdio_alive: .asciz "MDIO_ALIVE   = 0x"
str_mdio_link:  .asciz "MDIO_LINK    = 0x"
str_done:       .asciz "\r\n=== DUMP COMPLETE ===\r\n"
str_nl:         .asciz "\r\n"
.align 4
