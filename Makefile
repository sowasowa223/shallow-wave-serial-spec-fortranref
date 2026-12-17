# Build for target fortran_cpu_serial 0.2.0 (spec/targets/fortran_cpu_serial.yaml).
FC      := gfortran
FFLAGS  := -std=f2008 -O2 -fimplicit-none -Wall -Wextra -fcheck=bounds
NFFLAGS := $(shell nf-config --fflags)
NFLIBS  := $(shell nf-config --flibs)
PYTHON  := python3
# Tests judge some values for exact equality (tests.md), so -Wcompare-reals is silenced there only.
TFLAGS  := $(FFLAGS) -Wno-compare-reals

BUILD   := build
TBIN    := tests/bin
SPECC   := spec/component/dynamics/shallow_water

COMPONENTS := periodic centered2 primitive_rhs euler vorticity
COMP_OBJS  := $(COMPONENTS:%=$(BUILD)/%_mod.o)

.PHONY: all test test-components test-pulse clean
.SECONDARY:

all: pulse

pulse: $(COMP_OBJS) $(BUILD)/pulse_mod.o $(BUILD)/pulse.o
	$(FC) $(FFLAGS) -o $@ $^ $(NFLIBS)

$(BUILD)/%_mod.o: src/%_mod.f90 | $(BUILD)
	$(FC) $(FFLAGS) -J$(BUILD) -c $< -o $@

$(BUILD)/pulse_mod.o: src/pulse_mod.f90 $(COMP_OBJS) | $(BUILD)
	$(FC) $(FFLAGS) $(NFFLAGS) -J$(BUILD) -c $< -o $@

$(BUILD)/pulse.o: src/pulse.f90 $(BUILD)/pulse_mod.o | $(BUILD)
	$(FC) $(FFLAGS) -J$(BUILD) -c $< -o $@

$(BUILD) $(TBIN):
	mkdir -p $@

# ---- component tests: expected values are extracted from each tests.md ----
$(TBIN)/expected_%.f90: $(SPECC)/%/tests.md tests/gen_expected.py | $(TBIN)
	$(PYTHON) -I tests/gen_expected.py $< $* > $@

$(TBIN)/testlib.o: tests/testlib.f90 | $(TBIN)
	$(FC) $(FFLAGS) -J$(TBIN) -c $< -o $@

$(TBIN)/expected_%.o: $(TBIN)/expected_%.f90 | $(TBIN)
	$(FC) $(FFLAGS) -J$(TBIN) -c $< -o $@

$(TBIN)/test_%: tests/test_%.f90 $(BUILD)/%_mod.o $(TBIN)/expected_%.o $(TBIN)/testlib.o
	$(FC) $(TFLAGS) -I$(BUILD) -J$(TBIN) -o $@ $< $(BUILD)/$*_mod.o $(TBIN)/expected_$*.o $(TBIN)/testlib.o

test: test-components test-pulse

test-components: $(COMPONENTS:%=$(TBIN)/test_%)
	@fail=0; for c in $(COMPONENTS); do echo "== $$c"; ./$(TBIN)/test_$$c || fail=1; done; exit $$fail

test-pulse: pulse
	$(PYTHON) tests/run_pulse_tests.py

clean:
	rm -rf $(BUILD) $(TBIN) pulse *.nc
