# EE 671 Course Project - II
This Repository contains our Verilog code an the entire project documentation for the EE671 Course Project - 2, IIT Bombay.

This Project was executed to learn more about the process from the point of writing the Verilog Code to creating a Valid GDS-II file (commonly referred to as RTL-to-GDSII flow) 

## Proposed Topic:
An ALU for $(m \times n)$ matrices $(1 \le m,n \le 4)$ with 8-bit signed integer entries, supported the following operations: transpose, addition, subtraction, multiplication, and inverse.

Input Ports: clk, opcode, rst, enable, A, B
Output Ports: order_err, singular_err, done, C, Result_Valid

## Tools Utilized:
* iverilog
* Cadence Genus
* Cadence Innovus

## Directory Structure:
The directory structure of the project is as follows:

```text
├── fv/
├── Verilog/
├── Synthesis/
├── Verification/
└── Physical Design/
```

> [!NOTE]
> Due to the proprietary nature and the licensing restrictions of the tools and PDK that were used during this project, we are unfortunately not allowed to share the constraints, scripts and logs (everything from Gate Level Simulation), hence the missing directories and files.

### Future Scope:
Performing the entire RTL-to-GDSII flow WHILE trying to maintain the same directory structure as the project using the open source tools and PDK for the sake of completeness in the repo.

## Authors:
- Advay Bapat (23B1225)
- Dinesh Methre (23B1228)
- Pranav Malpani (23B1279)
- Suketu Patni (23B1299)