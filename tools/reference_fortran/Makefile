# Fortran reference for the pulse centered2_euler expected values (used by
# tools/reference/make_golden.py). Same compiler rules as the target
# spec/targets/fortran_cpu_serial.yaml: IEEE double, no -ffast-math.
FC      := gfortran
FFLAGS  := -O2 -cpp -ffree-line-length-none
NFFLAGS := $(shell nf-config --fflags)
NFLIBS  := $(shell nf-config --flibs)
BUILD   ?= build

SRC := constants initialize calculation mod_netcdf main
OBJ := $(SRC:%=$(BUILD)/%.o)

$(BUILD)/wave.exe: $(OBJ)
	$(FC) $(FFLAGS) -o $@ $(OBJ) $(NFLIBS)

$(BUILD)/%.o: %.f90 | $(BUILD)
	$(FC) $(FFLAGS) $(NFFLAGS) -J$(BUILD) -c $< -o $@

$(BUILD)/initialize.o $(BUILD)/calculation.o $(BUILD)/mod_netcdf.o: $(BUILD)/constants.o
$(BUILD)/main.o: $(BUILD)/constants.o $(BUILD)/initialize.o $(BUILD)/calculation.o $(BUILD)/mod_netcdf.o

$(BUILD):
	mkdir -p $@

clean:
	rm -rf $(BUILD)
