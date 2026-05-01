org 0x100
jmp start

; Data section
rectX: dw 35
rectY: dw 23
bulletX: dw 0
bulletY: dw 0
bulletActive: dw 0
bubbles: times 20 dw 1
bubbleY: times 20 dw 0  ; Y positions for each bubble (0=row 2, initialized later)
score: dw 0
msgScore: db 'Score: ',0
msgGameOver: db 'GAME OVER! Press any key...',0
gameOver: dw 0
bubbleSpeed: dw 0       ; Counter for bubble movement timing
oldTimer: dd 0          ; Store old timer interrupt vector

start:
    ; Clear screen
    mov ax, 0xb800
    mov es, ax
    xor di, di
    mov ax, 0x0720
    mov cx, 2000
    cld
    rep stosw
   
    ; Initialize bubble Y positions
    call initBubblePositions
   
    ; Hook timer interrupt for multitasking
    call hookTimer
   
    ; Draw initial game state
    call drawBubbles
    call drawRect
    call drawScore

gameLoop:
    ; Check if game is over
    cmp word [gameOver], 1
    jne .continue
    jmp endGame
   
.continue:
    ; Check for keyboard input (non-blocking)
    mov ah, 0x01
    int 0x16
    jz .noinput
   
    ; Get key
    mov ah, 0x00
    int 0x16
   
    ; Check for ESC
    cmp al, 27
    jne .checkArrows
    jmp exit
   
.checkArrows:
   
    ; Check arrows and space
    cmp ah, 0x4B
    je moveLeft
    cmp ah, 0x4D
    je moveRight
    cmp al, 32
    je shoot
   
.noinput:
    ; Update bullet if active
    cmp word [bulletActive], 1
    je updateBullet
    jmp gameLoop

moveLeft:
    cmp word [rectX], 0
    je gameLoop
    call eraseRect
    dec word [rectX]
    call drawRect
    jmp gameLoop

moveRight:
    cmp word [rectX], 70
    jge gameLoop
    call eraseRect
    inc word [rectX]
    call drawRect
    jmp gameLoop

shoot:
    cmp word [bulletActive], 1
    je gameLoop
    mov ax, [rectX]
    add ax, 5
    mov [bulletX], ax
    mov word [bulletY], 22
    mov word [bulletActive], 1
    jmp gameLoop

updateBullet:
    call eraseBullet
    dec word [bulletY]
    cmp word [bulletY], 0
    jl .bulletDone
    call drawBullet
    call checkCollision
    cmp ax, 1
    je .bulletDone
    jmp gameLoop
   
.bulletDone:
    call eraseBullet
    mov word [bulletActive], 0
    jmp gameLoop

endGame:
    ; Display Game Over message
    mov ax, 0xb800
    mov es, ax
    mov di, (12*80 + 25)*2  ; Center of screen
    mov si, msgGameOver
    mov ah, 0x4E  ; Bright red on yellow
.printMsg:
    lodsb
    cmp al, 0
    je .waitKey
    stosw
    jmp .printMsg
.waitKey:
    ; Wait for keypress
    mov ah, 0x00
    int 0x16
    jmp exit

; Initialize bubble Y positions
initBubblePositions:
    push ax
    push bx
    push cx
   
    ; First row (bubbles 0-9) at Y=2
    mov bx, 0
    mov cx, 10
.row1:
    mov ax, bx
    shl ax, 1
    mov si, bubbleY
    add si, ax
    mov word [si], 2
    inc bx
    loop .row1
   
    ; Second row (bubbles 10-19) at Y=4
    mov cx, 10
.row2:
    mov ax, bx
    shl ax, 1
    mov si, bubbleY
    add si, ax
    mov word [si], 4
    inc bx
    loop .row2
   
    pop cx
    pop bx
    pop ax
    ret

; Timer interrupt handler for multitasking
timerISR:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es
    push ds
   
    push cs
    pop ds
   
    ; Call old timer interrupt
    pushf
    call far [cs:oldTimer]
   
    ; Update bubble movement counter
    inc word [bubbleSpeed]
    cmp word [bubbleSpeed], 18 ; Move bubbles every ~2 timer ticks (~110ms)
    jl .done
    mov word [bubbleSpeed], 0
   
    ; Move bubbles down
    call moveBubblesDown
   
.done:
    pop ds
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    iret

; Hook timer interrupt
hookTimer:
    push ax
    push bx
    push es
   
    ; Get old interrupt vector (int 0x08)
    mov ax, 0x3508
    int 0x21
    mov word [oldTimer], bx
    mov word [oldTimer+2], es
   
    ; Set new interrupt vector
    mov ax, 0x2508
    mov dx, timerISR
    push ds
    push cs
    pop ds
    int 0x21
    pop ds
   
    pop es
    pop bx
    pop ax
    ret

; Restore old timer interrupt
unhookTimer:
    push ax
    push dx
    push ds
   
    mov ax, 0x2508
    lds dx, [cs:oldTimer]
    int 0x21
   
    pop ds
    pop dx
    pop ax
    ret

; Move bubbles down
moveBubblesDown:
    push ax
    push bx
    push cx
    push si
   
    mov bx, 0
    mov cx, 20
   
.loop:
    ; Check if bubble exists
    mov ax, bx
    shl ax, 1
    mov si, bubbles
    add si, ax
    cmp word [si], 0
    je .next
   
    ; Erase bubble at old position
    push bx
    call eraseBubble
    pop bx
   
    ; Move bubble down
    mov ax, bx
    shl ax, 1
    mov si, bubbleY
    add si, ax
    inc word [si]
   
    ; Check collision with shooter box
    cmp word [si], 23
    jge .collision
   
    ; Draw bubble at new position
    push bx
    call drawSingleBubble
    pop bx
    jmp .next
   
.collision:
    ; Bubble hit the box - game over!
    mov word [gameOver], 1
   
.next:
    inc bx
    loop .loop
   
    pop si
    pop cx
    pop bx
    pop ax
    ret

; Erase a single bubble
eraseBubble:
    push es
    push ax
    push bx
    push cx
    push dx
    push di
   
    mov ax, 0xb800
    mov es, ax
   
    ; Get bubble Y position
    mov ax, bx
    shl ax, 1
    mov si, bubbleY
    add si, ax
    mov ax, [si]
   
    ; Calculate screen position
    mov cx, 80
    mul cx
   
    ; Calculate X position (bubble index * 4 + 10)
    push ax
    mov ax, bx
    cmp bx, 10
    jl .firstRow
    sub ax, 10
.firstRow:
    mov cx, 4
    mul cx
    add ax, 10
    pop dx
    add dx, ax
    shl dx, 1
    mov di, dx
   
    ; Erase bubble
    mov ax, 0x0720
    stosw
   
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    pop es
    ret

; Draw a single bubble
drawSingleBubble:
    push es
    push ax
    push bx
    push cx
    push dx
    push di
   
    ; Check if bubble exists
    mov ax, bx
    shl ax, 1
    mov si, bubbles
    add si, ax
    cmp word [si], 1
    jne .skip
   
    mov ax, 0xb800
    mov es, ax
   
    ; Get bubble Y position
    mov ax, bx
    shl ax, 1
    mov si, bubbleY
    add si, ax
    mov ax, [si]
   
    ; Calculate screen position
    mov cx, 80
    mul cx
   
    ; Calculate X position (bubble index * 4 + 10)
    push ax
    mov ax, bx
    cmp bx, 10
    jl .firstRow
    sub ax, 10
.firstRow:
    mov cx, 4
    mul cx
    add ax, 10
    pop dx
    add dx, ax
    shl dx, 1
    mov di, dx
   
    ; Draw bubble
    mov ah, 0x2E
    mov al, 'O'
    stosw
   
.skip:
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    pop es
    ret

; Draw all bubbles (updated for dynamic positions)
drawBubbles:
    push ax
    push bx
    push cx
   
    mov bx, 0
    mov cx, 20
   
.loop:
    push bx
    push cx
    call drawSingleBubble
    pop cx
    pop bx
    inc bx
    loop .loop
   
    pop cx
    pop bx
    pop ax
    ret

drawRect:
    push es
    push ax
    push cx
    push di
   
    mov ax, 0xb800
    mov es, ax
    mov ax, [rectY]
    mov cx, 80
    mul cx
    add ax, [rectX]
    shl ax, 1
    mov di, ax
   
    mov ah, 0x1E
    mov al, 0x20
    mov cx, 10
.row1:
    stosw
    loop .row1
   
    add di, 140
    mov cx, 10
.row2:
    stosw
    loop .row2
   
    pop di
    pop cx
    pop ax
    pop es
    ret

eraseRect:
    push es
    push ax
    push cx
    push di
   
    mov ax, 0xb800
    mov es, ax
    mov ax, [rectY]
    mov cx, 80
    mul cx
    add ax, [rectX]
    shl ax, 1
    mov di, ax
   
    mov ax, 0x0720
    mov cx, 10
.row1:
    stosw
    loop .row1
   
    add di, 140
    mov cx, 10
.row2:
    stosw
    loop .row2
   
    pop di
    pop cx
    pop ax
    pop es
    ret

drawBullet:
    push es
    push ax
    push cx
    push di
   
    mov ax, 0xb800
    mov es, ax
    mov ax, [bulletY]
    mov cx, 80
    mul cx
    add ax, [bulletX]
    shl ax, 1
    mov di, ax
   
    mov ah, 0x0E
    mov al, '*'
    stosw
   
    pop di
    pop cx
    pop ax
    pop es
    ret

eraseBullet:
    push es
    push ax
    push cx
    push di
   
    mov ax, 0xb800
    mov es, ax
    mov ax, [bulletY]
    mov cx, 80
    mul cx
    add ax, [bulletX]
    shl ax, 1
    mov di, ax
   
    mov ax, 0x0720
    stosw
   
    pop di
    pop cx
    pop ax
    pop es
    ret

; Updated collision detection for dynamic bubble positions
checkCollision:
    push bx
    push cx
    push dx
    push si
   
    mov bx, 0
    mov cx, 20
   
.checkLoop:
    ; Check if bubble exists
    mov ax, bx
    shl ax, 1
    mov si, bubbles
    add si, ax
    cmp word [si], 0
    je .nextBubble
   
    ; Get bubble Y position
    mov ax, bx
    shl ax, 1
    push si
    mov si, bubbleY
    add si, ax
    mov dx, [si]
    pop si
   
    ; Check if bullet Y matches bubble Y
    mov ax, [bulletY]
    cmp ax, dx
    jne .nextBubble
   
    ; Calculate bubble X position
    push bx
    mov ax, bx
    cmp bx, 10
    jl .calcX
    sub ax, 10
.calcX:
    mov cx, 4
    mul cx
    add ax, 10
    mov dx, ax
    pop bx
   
    ; Check if bullet X is within bubble range
    mov ax, [bulletX]
    cmp ax, dx
    jl .nextBubble
    add dx, 1
    cmp ax, dx
    jge .nextBubble
   
    ; Collision detected!
    mov ax, bx
    shl ax, 1
    mov si, bubbles
    add si, ax
    mov word [si], 0
   
    inc word [score]
    call drawScore
   
    mov ax, 1
    jmp .done
   
.nextBubble:
    inc bx
    loop .checkLoop
   
    mov ax, 0
   
.done:
    pop si
    pop dx
    pop cx
    pop bx
    ret

drawScore:
    push es
    push ax
    push bx
    push cx
    push dx
    push si
    push di
   
    mov ax, 0xb800
    mov es, ax
    xor di, di
    mov si, msgScore
   
.ds1:
    lodsb
    cmp al, 0
    je .ds2
    mov ah, 0x0F
    stosw
    jmp .ds1
   
.ds2:
    mov ax, [score]
    mov bx, 10
    mov cx, 0
    cmp ax, 0
    jne .ds_conv
    mov dl, '0'
    push dx
    inc cx
    jmp .ds_out
   
.ds_conv:
.ds_div:
    xor dx, dx
    div bx
    add dl, '0'
    push dx
    inc cx
    cmp ax, 0
    jne .ds_div
   
.ds_out:
    mov ah, 0x0F
.ds_pop:
    pop dx
    mov al, dl
    stosw
    loop .ds_pop
   
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop es
    ret

exit:
    ; Restore old timer interrupt
    call unhookTimer
   
    ; Clear screen
    mov ax, 0xb800
    mov es, ax
    xor di, di
    mov ax, 0x0720
    mov cx, 2000
    cld
    rep stosw
   
    ; Exit to DOS
    mov ax, 0x4c00
    int 0x21