/*
Benjamin Anderson II
10/16/2024

Lab 1 (Part 2)

This code will cause a TekBot connected to the AVR board to
move forward and when it touches an obstacle, it will reverse
and turn away from the obstacle and resume forward motion.

PORT MAP
Port B, Pin 5 -> Output -> Right Motor Enable
Port B, Pin 4 -> Output -> Right Motor Direction
Port B, Pin 6 -> Output -> Left Motor Enable
Port B, Pin 7 -> Output -> Left Motor Direction
Port D, Pin 5 -> Input -> Left Whisker
Port D, Pin 4 -> Input -> Right Whisker
*/

#define F_CPU 16000000
#include <avr/io.h>
#include <util/delay.h>
#include <stdio.h>

// Function Prototypes
void HitRight();
void HitLeft();

int main(void){
    // INIT
    DDRB  = 0b11110000; // Set PORTB as OUTPUT
    PORTB = 0b10010000; // Left and right motors active
    DDRD  = 0b00001111; // Set PORTD as INPUT
    PORTD = 0b11110000; // Active low input

    // Keep state of both whiskers
    int whisker_state;
    while(1){
        whisker_state = PIND & 0b00110000; // read only left & right whiskers

        // ! because active low
        if(!whisker_state) { // Both are active
            HitRight();
        } else if(!(whisker_state & 0b00100000)){ 
            HitLeft();
        } else if(!(whisker_state & 0b00010000)){
            HitRight();
        }
    }
}

void HitRight(){
    PORTB = 0b00000000; // Back up
    _delay_ms(2000);    // Wait two seconds
    PORTB = 0b00010000; // Turn Left (right motor on)
    _delay_ms(1000);    // Wait a second
    PORTB = 0b10010000; // Continue Forward
}

void HitLeft(){
    PORTB = 0b00000000; // Back up
    _delay_ms(2000);    // Wait two seconds
    PORTB = 0b10000000; // Turn Right (left motor on)
    _delay_ms(1000);    // Wait a second
    PORTB = 0b10010000; // Continue Forward
}
