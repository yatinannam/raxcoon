# clock.asm

Source: [src/clock.asm](../src/clock.asm). Uses [win64.inc](win64.md). Called by [main.asm](main.md) and [physics.asm](physics.md).

Turns real time into steps, exactly 60 for every second that passes. The raccoon falls at the same speed on a slow laptop and on a fast screen, because neither of them decides when a step happens.

## startClock

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `QueryPerformanceFrequency`, `CreateWaitableTimerExW`

Finds out how fast Windows' stopwatch counts, works out how many ticks make one step, and creates the timer. This kind of timer needs Windows 10 version 1803 or newer.

## resetClock

- **Inputs:** none
- **Output:** none
- **Calls:** `QueryPerformanceCounter`

Starts counting from this moment. Used when the pet starts to move after a rest.

## stepsDue

- **Inputs:** none
- **Output:** the number of steps to take now, in `eax`, and the number that really passed, in `edx`
- **Calls:** `QueryPerformanceCounter`

Divides the time since the last step by the length of a step. Whatever is left over stays on the clock for next time.

If more than a tenth of a second was missed, it gives up on catching up and returns 1. This happens after the computer wakes from sleep, or after the tray menu was open. Without it, the pet would make one giant leap.

It also happens on purpose. When all is still, we sleep for up to a second at a time. That is why there is a second answer: the world takes one step, but [the brain](brain.md) hears how long it really was, and knows when to blink.

## wakeAfter

- **Inputs:** `ecx` = a number of steps
- **Output:** none
- **Calls:** `QueryPerformanceCounter`, `SetWaitableTimer`

Sets the timer for the exact moment when that many steps are due. While something moves, that is 1. When all is still, it is up to 60, a whole second.
