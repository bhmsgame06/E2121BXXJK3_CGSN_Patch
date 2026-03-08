#
# CGSN-patch (E2121BXXJK3) by BHmsWare.
# All names of called functions are taken from E2210XEIL1 symbols.
#

# fields

.equ a_atp_Result,				0xa85b5704
.equ s_atp_CurrentCommandInfo,	0xa85b67ac

# functions

.equ __0sprintf,				0x00452709
.equ strtoul,					0x005b017d
.equ Rtk50_11GetDynMemory,		0x00457f01
.equ RtkReleaseMemory,			0x00457ee1
.equ lk2_12start_menu_edit_fsm, 0x0020dff1
.equ atp3_200SendDataReq,		0x002ba0bd
.equ atp6_7CGSNCommand,			0x0018b4d5

# code

.thumb

CGSN_ShowVersion:
	push {r4, lr}
	
	ldr r0, =a_atp_Result
	ldr r0, [r0]
	adr r1, version_string
	
	ldr r4, =__0sprintf
	blx r4
	
	ldr r4, =atp3_200SendDataReq
	blx r4
	
	mov r0, #0
	
	pop {r4, pc}
	.p2align 2, 0

version_string:
	.asciz "\r\nCGSN-patch v1.4"
	.p2align 2, 0

CGSN_Command:
	push {r4-r7, lr}
	
	ldr r5, =s_atp_CurrentCommandInfo
	ldrb r0, [r5, #3]
	cmp r0, #0
	beq invoke_std_impl
	
	ldr r0, [r5, #28]
	ldrb r0, [r0]
	b cmd_read

invoke_std_impl:
	ldr r4, =atp6_7CGSNCommand
	blx r4
	pop {r4-r7, pc}

##################################################

cmd_read:
	# decoding 0 arg
	cmp r0, #0x30
	bne cmd_write
	
	ldr r4, =strtoul
	# decoding 1 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	blx r4
	mov r6, r0
	
	# decoding 2 arg
	ldr r0, [r5, #44]
	mov r1, #0
	mov r2, #16
	blx r4
	movs r7, r0
	beq _cmd_read_abort
	
	sub sp, #8
	
	# counter
	mov r0, #0
	str r0, [sp]
	
	# result buffer counter (2 reserved for CRLF)
	mov r0, #2
	str r0, [sp, #4]
	
	# r5 is a pointer to result buffer
	ldr r5, =a_atp_Result
	ldr r5, [r5]
	
	# CRLF
	ldr r3, =0x00000a0d
	strh r3, [r5]
	
	ldr r4, =__0sprintf
0:
		ldr r2, [sp]
		ldrb r2, [r6, r2]
		ldr r1, [sp, #4]
		add r0, r5, r1
		adr r1, hex_format_int8
		blx r4
		
		# increment counter
		ldr r1, [sp, #4]
		add r1, r0
		str r1, [sp, #4]
		ldr r1, [sp]
		add r1, #1
		str r1, [sp]
		cmp r1, r7
		blt 0b
	
	ldr r0, [sp, #4]
	ldr r4, =atp3_200SendDataReq
	blx r4
	
	add sp, #8
	
_cmd_read_abort:
	mov r0, #0
	pop {r4-r7, pc}
	
##################################################

cmd_write:
	# decoding 0 arg
	cmp r0, #0x31
	bne cmd_get_mem
	
	# decoding 1 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	mov r6, r0
	
	# decoding 2 arg
	ldr r7, [r5, #44]
	
	# byte array length
	ldrh r5, [r5, #40]
	lsr r5, #1
	cmp r5, #0
	beq _cmd_write_abort
	
	sub sp, #8
	
	# counter
	mov r0, #0
	str r0, [sp]

0:
		ldrh r0, [r7]
		add r7, #2
		str r0, [sp, #4]
		
		add r0, sp, #4
		mov r1, #0
		mov r2, #16
		ldr r4, =strtoul
		blx r4
		
		# increment counter
		ldr r1, [sp]
		strb r0, [r6, r1]
		add r1, #1
		str r1, [sp]
		cmp r1, r5
		blt 0b
	
	add sp, #8
	
_cmd_write_abort:
	mov r0, #0
	pop {r4-r7, pc}

##################################################

cmd_get_mem:
	cmp r0, #0x32
	bne cmd_release_mem
	
	# decoding 1 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	
	mov r1, r0
	mov r0, #0
	ldr r4, =Rtk50_11GetDynMemory
	blx r4
	
	ldr r5, =a_atp_Result
	ldr r5, [r5]
	
	# CRLF
	ldrh r3, =0x0a0d
	strh r3, [r5]
	
	mov r2, r0
	adr r1, hex_format_int32
	add r0, r5, #2
	ldr r4, =__0sprintf
	blx r4
	
	add r0, #2
	
	ldr r4, =atp3_200SendDataReq
	blx r4

_cmd_get_mem_abort:
	mov r0, #0
	pop {r4-r7, pc}

##################################################

cmd_release_mem:
	cmp r0, #0x33
	bne cmd_exec
	
	# decoding 1 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	
	ldr r4, =RtkReleaseMemory
	blx r4
	
_cmd_release_mem_abort:
	mov r0, #0
	pop {r4-r7, pc}

##################################################

cmd_exec:
	cmp r0, #0x34
	bne cmd_search
	
	# register count
	ldrh r7, [r5, #40]
	lsr r7, #3
	
	cmp r7, #0
	bne 0f
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	mov lr, r0
	b _cmd_exec_no_reg
0:
	cmp r7, #13
	ble 1f
	mov r7, #13

1:
	# decoding 2 arg
	ldr r6, [r5, #44]
	
	sub sp, #68
	
	mov r0, #0
	strb r0, [sp, #60]
	
	mov r0, #0
	str r0, [sp, #64]
2:
		ldr r0, [r6]
		str r0, [sp, #52]
		ldr r0, [r6, #4]
		str r0, [sp, #56]
		add r6, #8
		
		add r0, sp, #52
		mov r1, #0
		mov r2, #16
		ldr r4, =strtoul
		blx r4
		
		ldr r2, [sp, #64]
		lsl r1, r2, #2
		add r1, sp
		str r0, [r1]
		add r2, #1
		str r2, [sp, #64]
		cmp r2, r7
		blt 2b
	
	# decoding 1 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	
	mov lr, r0
	
	# dumping values from stack to registers
	add sp, #32
	pop {r0-r4}
	mov r8, r0
	mov r9, r1
	mov r10, r2
	mov r11, r3
	mov r12, r4
	sub sp, #52
	pop {r0-r7}
	add sp, #36

_cmd_exec_no_reg:
	blx lr
	
	# dumping values from registers to stack
	sub sp, #20
	push {r0-r7}
	mov r0, r8
	mov r1, r9
	mov r2, r10
	mov r3, r11
	mov r4, r12
	add sp, #52
	push {r0-r4}
	sub sp, #32
	
	# printing result registers
	ldr r5, =a_atp_Result
	ldr r5, [r5]
	
	# CRLF
	ldr r3, =0x00000a0d
	strh r3, [r5]
	add r5, #2
	
	mov r6, #0
	
0:
		mov r0, r5
		adr r1, hex_format_int32
		pop {r2}
		ldr r4, =__0sprintf
		blx r4
		
		add r5, r0
		
		add r6, #1
		cmp r6, #13
		blt 0b
	
	mov r0, #106
	ldr r4, =atp3_200SendDataReq
	blx r4
	
_cmd_exec_abort:
	mov r0, #0
	pop {r4-r7, pc}

##################################################

cmd_search:
	# decoding 0 arg
	cmp r0, #0x35
	bne cmd_read_word
	
	sub sp, #20
	
	# search byte array length
	ldrh r0, [r5, #48]
	lsr r0, #1
	str r0, [sp, #4]
	
	# decoding 3 arg
	ldr r7, [r5, #52]
	
	ldr r4, =strtoul
	
	# decoding 3 arg
	ldr r0, [r5, #44]
	mov r1, #0
	mov r2, #16
	blx r4
	mov r6, r0
	
	# decoding 3 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	blx r4
	mov r5, r0
	
	# checking if first byte being masked by "??"
	ldrh r0, [r7]
	lsl r1, r0, #24
	lsr r1, #24
	cmp r1, #0x3f
	bne _cmd_search_first_byte
	mov r0, #1
	lsl r0, #31
	str r0, [sp, #12]
	b _cmd_search_start
	
_cmd_search_first_byte:
	str r0, [sp, #16]
	add r0, sp, #16
	mov r1, #0
	mov r2, #16
	blx r4
	str r0, [sp, #12]
	
_cmd_search_start:
	# result
	mov r0, #0
	str r0, [sp]
	# searching index
	mov r0, #1
	str r0, [sp, #8]
	add r6, r5
	
0:
	cmp r5, r6
	bge _cmd_search_result
	
	ldr r0, [sp, #12]
	cmp r0, #0
	bmi 4f
	
	ldrb r1, [r5]
	
	cmp r1, r0
	bne 3f
	
4:
	ldr r0, [sp, #8]
1:
	ldr r1, [sp, #4]
	cmp r0, r1
	bge _cmd_search_found
	
	lsl r0, #1
	ldrh r1, [r7, r0]
	lsl r2, r1, #24
	lsr r2, #24
	cmp r2, #0x3f
	beq _cmd_search_inc
	
	str r1, [sp, #16]
	add r0, sp, #16
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	
	ldr r3, [sp, #8]
	ldrb r3, [r5, r3]
	cmp r0, r3
	bne 2f
	
_cmd_search_inc:
	ldr r0, [sp, #8]
	add r0, #1
	str r0, [sp, #8]
	b 1b
	
2:
	mov r0, #1
	str r0, [sp, #8]
3:
	add r5, #1
	b 0b
	
_cmd_search_found:
	str r5, [sp]
	
_cmd_search_result:
	ldr r0, =a_atp_Result
	ldr r0, [r0]
	ldr r3, =0x0a0d
	strh r3, [r0]
	add r0, #2
	
	adr r1, hex_format_int32
	ldr r2, [sp]
	ldr r4, =__0sprintf
	blx r4
	
	add r0, #2
	
	ldr r4, =atp3_200SendDataReq
	blx r4

_cmd_search_abort:
	add sp, #20
	
	mov r0, #0
	pop {r4-r7, pc}

##################################################

cmd_read_word:
	# decoding 0 arg
	cmp r0, #0x36
	bne cmd_print_current_mcc
	
	# decoding 1 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	
	ldr r2, [r0]
	adr r1, hex_format_int32
	ldr r0, =a_atp_Result
	ldr r0, [r0]
	ldr r3, =0x78300a0d
	str r3, [r0]
	add r0, #4
	
	ldr r4, =__0sprintf
	blx r4
	
	add r0, #4
	
	ldr r4, =atp3_200SendDataReq
	blx r4
	
_cmd_read_word_abort:
	mov r0, #0
	pop {r4-r7, pc}

##################################################

cmd_print_current_mcc:
	# decoding 0 arg
	cmp r0, #0x37
	bne cmd_run_mcc
	
	# gs_look.s_me.p_mcc
	ldr r2, =0xa844a54c
	ldr r2, [r2]
	adr r1, hex_format_int32
	ldr r0, =a_atp_Result
	ldr r0, [r0]
	ldr r3, =0x00000a0d
	strh r3, [r0]
	add r0, #2
	
	ldr r4, =__0sprintf
	blx r4
	
	add r0, #2
	
	ldr r4, =atp3_200SendDataReq
	blx r4
	
_cmd_print_current_mcc_abort:
	mov r0, #0
	pop {r4-r7, pc}

##################################################

cmd_run_mcc:
	# decoding 0 arg
	cmp r0, #0x38
	bne cmd_write_word
	
	# decoding 1 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	mov r1, #0
	
	ldr r4, =lk2_12start_menu_edit_fsm
	blx r4
	
_cmd_run_mcc_abort:
	mov r0, #0
	pop {r4-r7, pc}

##################################################

cmd_write_word:
	# decoding 0 arg
	cmp r0, #0x39
	bne _cmd_write_word_abort
	
	# decoding 1 arg
	ldr r0, [r5, #36]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	mov r6, r0
	
	# decoding 2 arg
	ldr r0, [r5, #44]
	mov r1, #0
	mov r2, #16
	ldr r4, =strtoul
	blx r4
	
	str r0, [r6]
	
_cmd_write_word_abort:
	mov r0, #0
	pop {r4-r7, pc}
	.p2align 2, 0

hex_format_int32:
	.asciz "%08X"
	.p2align 2, 0

hex_format_int8:
	.asciz "%02X"
	.p2align 2, 0
