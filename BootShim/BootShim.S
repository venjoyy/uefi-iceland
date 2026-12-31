_Head:
  adr   x1, _Payload    /* Set _Entry address */
  b     _Start          /* Jump to the real code */

#if REQUIRES_KERNEL_HEADER == 1
_StackBase:
  .quad FD_BASE         /* Text Offset */

_StackSize:
  .quad FD_SIZE + (_Payload - _Head) /* Complete shim and payload */
  .quad 0               /* Flags */
  .quad 0               /* Reserved */
  .quad 0               /* Reserved */
  .quad 0               /* Reserved */
  .ascii "ARM\x64"      /* ARM64 Magic */
  .long 0               /* Reserved */
#endif

_Start:
  mov   x4, x1
  ldr   x5, =FD_BASE
  cmp   x4, x5
  beq   _Entry
  ldr   x6,  =FD_SIZE

_CopyLoop:
  ldp   x2, x3, [x4], #16
  stp   x2, x3, [x5], #16
  subs  x6, x6, #16
  b.ne  _CopyLoop
  ldr   x5, =FD_BASE

_Entry:
  /* Publish the optional embedded UNXNFAT1 payload in the UEFI-reserved mailbox. */
  adr   x13, _Head
  ldr   x14, [x13, #16]         /* ARM64 image_size, patched by bootimg.py */
  sub   x15, x1, x13            /* offset of _Payload in the kernel image */
  ldr   x12, =FD_SIZE
  add   x15, x15, x12           /* payload offset after BootShim + firmware volume */
  add   x12, x1, x12            /* payload physical address */
  sub   x14, x14, x15           /* payload byte length */
  ldr   x11, =0xC68FF000        /* reserved page in FD_Reserved (0xC6800000..0xC6900000) */
  movz  x10, #0x4E55
  movk  x10, #0x4E58, lsl #16
  movk  x10, #0x4452, lsl #32
  movk  x10, #0x314B, lsl #48  /* little-endian "UNXNRDK1" */
  stp   x10, x12, [x11]
  str   x14, [x11, #16]
  dc    cvac, x11
  dc    cvac, x12

  /* Publish the copied instructions before executing them. */
  dsb   sy
  mrs   x9, ctr_el0
  ubfx  x9, x9, #16, #4
  mov   x10, #4
  lsl   x9, x10, x9
  sub   x10, x9, #1
  bic   x8, x5, x10
  ldr   x7, =FD_SIZE
  add   x7, x5, x7

_CleanLoop:
  dc    cvac, x8
  add   x8, x8, x9
  cmp   x8, x7
  b.lo  _CleanLoop
  dsb   sy
  ic    iallu
  dsb   sy
  isb
  br    x5

_Dead:
  b     _Dead

.text
.ltorg
.align 4

_Payload:
