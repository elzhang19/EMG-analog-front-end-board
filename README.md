## Background
Electromyography (EMG) measures electrical signals produced by skeletal muscles in response to nerve stimulation. When muscles contract, they generate an intracellular voltage deflection of ~100mV. However, this voltage deflection is greatly attenuated by tissue and skin. This results in surface EMG readings (measurements from electrodes attached to skin) in the range of microvolts to <5 millivolts for large muscles. Therefore, these signals cannot be directly read by a standard multimeter or oscilloscope.

My goal was to create an analog front-end that amplifies and filters EMG signals. I decided to implement the circuitry on a PCB that could interface with an oscilloscope as well as a microcontroller through GPIO pins that have ADC capability. I used this project (https://github.com/HMS-RIC/EMG-EEG-Amplifier/tree/master) as reference, with some modifications to its circuit design to (1) more effectively block 60Hz mains interference and (2) create separate outputs for reading by an oscilloscope and microcontroller.

Additionally, I wrote a short MATLAB script for further processing of the digital signal output by an oscilloscope or microcontroller. It performs rectification, normalization, and envelope.

The inspiration for this project came from an EMG sensing prototype I made for a hackathon, for which I bought an EMG board from Amazon. I wanted to delve deeper into the workings of this board and to learn more about its underlying op amp topologies and filters. 

## Circuit design
I designed and simulated the circuit in LTSpice.
For the first stage of the circuit, I used an instrumentation amplifier to reject common-mode noise and provide gain to the differential EMG signal.
<img width="2147" height="1047" alt="image" src="https://github.com/user-attachments/assets/1d89bf7e-4071-486c-ab2b-872750bde400" />

Although electrical mains interference is theoretically a common noise signal, differences in skin-electrode impedances between the two electrodes can arise, converting this mains noise into a differential signal that the instrumentation amplifier cannot reject. This justifies the need for a notch filter that eliminates 60Hz noise.
<img width="1445" height="667" alt="image" src="https://github.com/user-attachments/assets/91f96065-bdb5-487c-9104-069d98699d23" />

I determined these resistances and capacitances in the circuitry surrounding the op amps from an online calculator for active twin-T notch filters: https://www.changpuak.ch/electronics/Active_Notch_Filter.php.
<img width="1407" height="1062" alt="image" src="https://github.com/user-attachments/assets/4fc54fd5-8fa6-46f4-bf46-af3c0669ea36" />

Lastly, I implemented a non-inverting summing amplifier to fit the signal within the 0.2-2.4V linear operating range of an ESP32 microcontroller.
<img width="1462" height="640" alt="image" src="https://github.com/user-attachments/assets/494d209b-3df9-4166-bc38-9a759e504c1e" />

To determine the resistance values above, I did the following math:
<img width="1087" height="722" alt="image" src="https://github.com/user-attachments/assets/6e62b9e1-ae9a-4108-b197-d8fa805eae77" />
<img width="822" height="210" alt="image" src="https://github.com/user-attachments/assets/d3506d46-a7a3-4567-a3db-01a1c43d3a65" />

I want to manipulate the voltage of the signal within a 0.2-2.4V range, which has amplitude of 1.1V. So for a 400mV signal, we want a 2.5x gain.  
(1 + RA/RB)/2 = 2.5 => 1 + RA/RB = 5 => RA/RB = 4  
=> standard resistor values RA = 10k Ohms, RB = 2.49K Ohm  
Check: RA/RB = 10/2.49 = 4.0161 => (1+4.0161/1)/2 = 2.5081

Based on simulation results, I want the offset to be 1.3V. I will obtain this voltage by applying a voltage divider network powered by the 3.3V power supplied by an ESP32.  
1.3 = 2.5*V2; apply gain from the previous step  
V2 = 0.52V  
3.3/0.52 = 6.3462  
Get voltage divider 82.5k ohms / 13k ohms from ESP32 3.3V source.

Check:
3.3*(13/82.5) = 0.52
Voffset = 2.5*0.52 = 1.3

## Circuit simulation
I performed a suite of simulation tests in LTSpice.

### AC sweep
This is a Bode plot confirming the gain from the instrumentation amplifier. This shows a gain of 46dB (~200x voltage gain).
<img width="2235" height="1345" alt="image" src="https://github.com/user-attachments/assets/9918027f-5dc0-4447-af0b-bd83e78d1dd8" />

This is a Bode plot of the output of the notch filter. The downward peak is at 58.8Hz, which can be adjusted to 60Hz using a potentiometer in series with one of the resistors.
<img width="2237" height="1332" alt="image" src="https://github.com/user-attachments/assets/202cce3e-c96e-4913-b02d-2fb629d9c171" />

With standard resistor values, the gain is ~27dB at 60Hz exactly, compared with a gain of 45dB.
<img width="2235" height="1340" alt="image" src="https://github.com/user-attachments/assets/105432c9-1d64-411d-b699-e6fb53a9d4c5" />

Bode plots of the output of the non-inverting summing amplifier largely resemble those of the output of the notch filter, so I have omitted them for brevity.

### Transient analysis
Output of instrumentation amplifier, given 500uV electrode sources:
<img width="2239" height="1337" alt="image" src="https://github.com/user-attachments/assets/7ba889b1-1eb3-40ee-9098-608c553109ed" />
<img width="2242" height="1332" alt="image" src="https://github.com/user-attachments/assets/8c324baf-0c6b-4b26-8a78-2c3cb824e6e2" />

Peak-to-peak voltage: 100.8mV - (-101.4mV) = 202.2mV
Amplitude: 202.2mV / 2 = 101.1mV
DC offset: (100.8mV - 101.4mV) / 2 = -0.3mV (quite minimal)
Current output oscillates between 2uA and -2uA (global minimum is ~-2.5uA).

Output of notch filter:
<img width="2240" height="1345" alt="image" src="https://github.com/user-attachments/assets/15514414-2704-4c95-afec-5712ea1814ae" />
<img width="2242" height="1340" alt="image" src="https://github.com/user-attachments/assets/27c3dced-dc55-4b73-bb0f-d564d31c1987" />

Peak-to-peak voltage: 99.0 - (-99.8mV) = 198.8mV
Amplitude = 198.8mV / 2 = 99.4mV
DC offset: (99.0mV - 99.8mV) / 2 = -0.4mV (quite minimal)
This shows that the signal barely attenuates as it passes through the notch filter.

To stress test Schottky diode clamping circuit, I increased the electrode sources to 5mV, which is the maximum expected raw sEMG voltage:
<img width="1438" height="1330" alt="image" src="https://github.com/user-attachments/assets/22479c30-0337-4d8e-9cb1-a2eb019c4541" />
This will be safe for an ESP32!

### Common mode rejection ratio sweep
If the two electrodes are fed the same signal, the resulting voltage amplitude is negligible.
<img width="1441" height="1342" alt="image" src="https://github.com/user-attachments/assets/711ef248-e345-4767-ba86-f91cc69e8fee" />

### Power supply rejection ratio (PSRR) sweep
When I add an AC ripple of magnitude 1V to the positive supply rail, +VS, the attenuation is at its minimum at -104dB. I observe the same result when adding AC ripple of magnitude 1V to the negative supply rail, -VS.

Therefore, for EMG signals which live in the 0-500Hz range (dominant between 5-15Hz), the circuit effectively attenuates power supply ripple and regulator noise!
<img width="1435" height="1335" alt="image" src="https://github.com/user-attachments/assets/aa72e776-0a7d-46d8-9817-8993143aabdb" />

### Monte Carlo analysis
This test randomly varies every resistor and capacitor value within their manufacturing tolerances over 30 simulated circuit builds to see if notch filter breaks. From the plot, the circuit behaves as expected in all cases.
<img width="1439" height="1337" alt="image" src="https://github.com/user-attachments/assets/fcf86cbd-42e0-4a99-9256-cb8cd2b7dbbf" />

## PCB layout
I created the schematic and layout of the PCB in Altium Designer. I decided to make a 4-layer PCB, mainly because I wanted at least one ground plane and was having difficulties routing all the traces on one single layer without crossing them. I designed this stackup with signal planes on the top and bottom layers, plus two internal ground planes tied together with stitching vias distributed evenly throughout the board.

2D view:
<img width="1827" height="655" alt="image" src="https://github.com/user-attachments/assets/16143bf8-a18d-4d2f-85bd-fe9a5d4ac7ad" />

3D view:
<img width="1920" height="660" alt="image" src="https://github.com/user-attachments/assets/fdbaff4e-66b9-494d-a3fb-2b5c58cc592e" />

## Board assembly
I decided to use a +-9V dual power supply made up of two 9V batteries. Using batteries instead of wall power supplies is required when a circuit is connected to the human body. [] However, battery wires can easily act as antennas for ambient room noise, so some 60Hz mains noise can still be picked up by the circuit, justifying the notch filter.

I assembled and tested the board in two main stages. I first soldered on the pin headers, instrumentation amplifier and its surrounding circuitry (e.g. decoupling capacitors, RC filters, gain resistor). This allowed me to ensure they were properly soldered on and functioning to save potential debugging headaches later.

I checked that pin 5 on the instrumentation amplifier was properly tied to ground, and indeed, the multimeter between pin 5 and GND read 0.135 ohms. I then tied pins 2 and 3 (representing the positive and negative EMG electrodes) using copper tape and checked that the output voltage on pin 6 was zero when power was supplied. This is essentially the real-life/hardware equivalent of the common mode rejection ratio sweep in simulation.
<img width="4080" height="3060" alt="IMG_20260830_164313963_HDR" src="https://github.com/user-attachments/assets/484ffbf9-717b-4059-9f9f-f0dc6384315f" />
<img width="4080" height="3060" alt="IMG_20260830_164320394_HDR" src="https://github.com/user-attachments/assets/a63d5944-338a-488c-9b18-9c01635b428c" />

We have a negligible signal output given common mode input!

This is the final assembled board:
<img width="4080" height="3060" alt="IMG_20260831_224104453_HDR" src="https://github.com/user-attachments/assets/0213cf8b-ed7f-4ae1-99aa-1d0a7b034b3a" />

## Test
To set up the EMG measurement, I placed two electrodes (red, blue) ~1-2cm apart on my bicep. I placed the third electrode (black) on the same arm's elbow (specifically, the bony part). I probed the PCB's oscilloscope output pin, put the scope on roll mode, then observed the display.

Initially, the amplitude of the signal was not changing as I flexed my bicep. I then realized the high pass filter going into the instrumentation amplifier had a high pass frequency of 0.1Hz instead of 10Hz, which likely caused motion artifacts (which are generally 0.5-5Hz) to go through. I desoldered the 1uF capacitors and replaced them with 4.6nF capacitors on both the EMG_P and EMG_N lines. This would lead to a cutoff frequency of ~22.6Hz, which eliminates the common frequency range of motion artifacts and preserves most of the EMG signal, which lies in the range of 20-500Hz. This fixed the issue - at rest, the amplitude of the signal hovers around 27mV when my arm is at rest, then spikes up to ~200mV when I flex my bicep.

I will generate bode plots as per simulation section: output of the instrumentation amplifier, output of notch filter, common mode rejection ratio sweep, and power supply rejection ratio sweep.

## Digital signal processing
As mentioned, the small MATLAB script implements rectification, normalization, and envelope on the digital signal as read from an oscilloscope or microcontroller. I chose not to implement these filters in the hardware/analog domain to reduce costs and provide more flexibility in presentation of the data which is non-essential. On the other hand, the 60Hz mains interference is a constant frequency that requires filtering out, which was why I implemented a filter in the hardware domain.

## Potential future developments
A more advanced version of this board would incorporate a microcontroller or ADC chip that digitizes the output signal so it can be passed to any analog or digital GPIO pin on a microcontroller. This board could also send signals directly to a computer over USB without a microcontroller. Another potential development would be to incorporate a chip to enable wireless BLE communication, further reducing the amount of intermediary hardware between the board and a computer.
