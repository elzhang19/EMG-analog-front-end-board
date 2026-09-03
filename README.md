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

I want to manipulate the voltage of the signal within a 0.2-2.4V range, which has amplitude of 1.1V. So for a 400mV signal, want a 2.5x gain. 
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
