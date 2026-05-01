# PopStorm-Shooter-x86-Assembly-Based-Bubble-Shooter-Game
A retro-style Bubble Shooter game developed in x86 Assembly Language (NASM). The project demonstrates low-level hardware interaction, real-time interrupt handling, and direct video memory management in DOS environment.

Key Technical Features:

Custom Interrupt Service Routine (ISR): Implemented a custom Timer Interrupt (int 0x08) handler for multitasking, allowing bubbles to move down independently while the player moves the shooter box.

Direct Video Memory Access: Utilized segment 0xb800 for high-performance text-mode rendering, manipulating character attributes for colors and movement.

Interrupt Hooking/Unhooking: Safely hooked the system timer interrupt to manage game loops and ensured system stability by unhooking (restoring) the original interrupt upon exit.

Collision Logic: Low-level coordinate comparison between active bullet variables and dynamic bubble arrays for score tracking.

Keyboard Handling: Used int 0x16 for non-blocking input, enabling smooth control of the shooter box (Left/Right) and firing mechanism (Space).

Controls:

Left/Right Arrows: Move the shooter box.

Spacebar: Fire bullet.

Esc: Exit game.

Tech Stack:

Language: x86 Assembly (Intel Syntax)

Assembler: NASM

Platform: DOSBox / 16-bit DOS environment
