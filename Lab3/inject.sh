#!/bin/bash

sudo avrdude -c avr109 -p m32u4 -P /dev/ttyACM0 -U flash:w:"$1".hex
