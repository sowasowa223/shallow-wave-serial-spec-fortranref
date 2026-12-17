module constants
!-------------------------------------------------------------------------------------|90
!< Module to hold global variables and parameters
!< Sowa Shiohama (12/11/2024)
!< Modified (2026-12-17): parameters are read at run time from the namelist
!<   &pulse_config of the pulse spec (shallow-wave-serial-spec), with the same defaults.
!-------------------------------------------------------------------------------------|90

  implicit none
!-------------------------------------------------------------------------------------|90
  public
  !< physical parameters (defaults = pulse spec §5)
  integer, parameter :: DP       = 8              !< standard double precision
  integer, parameter :: RP       = 4              !< standard single precision
  real(8), parameter :: pi       = 3.1415926535d0 !< circular constant
  real(8)            :: nu       = 2.d-4          !< diffusion coefficiency
  real(8)            :: base_hgt = 0.6d0          !< base height on hydrostatic condition
  real(8)            :: grav     = 9.80665d0      !< gravity acceleration
  real(8)            :: cor_f    = 7.29d-5        !< coriolis parameter (= 2 omg sin(pi/6), omg = 7.29e-5)
!-------------------------------------------------------------------------------------|90
  !<  model information
  character(7)       :: version = '1.0'                       !< model version
  character(26)      :: idate   = '12/11/2024'                !< analysis process date
  character(8)       :: mdate   = '12/11/2024'                !< model version date
  character(8)       :: mname   = '2D_SHALLOW_WAVE_SIMULATION'!< model name
  character(80)      :: case    = 'test-1'                          !< id-string to identify a case-name(set in CaseName file)
  character(80)      :: caseid  = ''                          !< id-string to identify a run

  real(RP), parameter :: cc_threshold = 1.0E-2                ! mixing ratio [g/kg]
!-------------------------------------------------------------------------------------|90
  !< grid parameters (nx, ny = number of physical cells; ni, nj include the halo)
  integer            :: tstep = 600      !< length or records
  real(8)            :: dt = 1200.d0     !< [s]
  real(8)            :: dx = 100.d3      !< [m]
  real(8)            :: dy = 100.d3      !< [m]
  integer            :: nx = 42          !< number of physical cells in x-axis
  integer            :: ny = 42          !< number of physical cells in y-axis
  integer, parameter :: halo = 1
  integer            :: ni, nj, xs, xe, ys, ye
!-------------------------------------------------------------------------------------|90
  !< initial perturbation
  real(8)            :: x_c = 2000.d3    !< [m] center (x-axis)
  real(8)            :: y_c = 2000.d3    !< [m] center (y-axis)
  real(8)            :: radius = 400.d3  !< [m] radius
  real(8)            :: amplitude = 1.d-1!< [m] amplitude
!-------------------------------------------------------------------------------------|90
  character(64)      :: profile_id      = 'centered2_euler'
  character(16)      :: profile_version = '0.2.0'
  character(256)     :: output_path     = 'OUTPUT.nc'
!-------------------------------------------------------------------------------------|90
  !< option for calculation
  logical :: adv_backward = .false.   !< if calculate advection backward
  logical :: do_coriolis  = .true.    !< if contain coriolis
  logical :: do_diffusion = .true.    !< if contain diffusion

contains
!-------------------------------------------------------------------------------------|90
  subroutine read_config()
    integer :: nargs, unit, ios
    character(512) :: path
    integer :: nsteps
    real(8) :: depth_ref, gravity, f_cor
    namelist /pulse_config/ profile_id, profile_version, nx, ny, dx, dy, dt, nsteps, &
                            depth_ref, gravity, nu, f_cor, x_c, y_c, radius, amplitude, &
                            output_path
! -----
    nsteps = tstep; depth_ref = base_hgt; gravity = grav; f_cor = cor_f

    nargs = command_argument_count()
    if (nargs == 1) then
      call get_command_argument(1, path)
      open(newunit=unit, file=trim(path), status='old', action='read', iostat=ios)
      if (ios /= 0) error stop 'cannot open config'
      read(unit, nml=pulse_config, iostat=ios)
      if (ios /= 0) error stop 'cannot read &pulse_config'
      close(unit)
    else if (nargs > 1) then
      error stop 'usage: wave.exe [config]'
    endif

    if (trim(profile_id) /= 'centered2_euler') error stop 'only centered2_euler is implemented'

    tstep = nsteps; base_hgt = depth_ref; grav = gravity; cor_f = f_cor
    ni = nx + 2*halo
    nj = ny + 2*halo
    xs = 1 + halo
    xe = ni - halo
    ys = 1 + halo
    ye = nj - halo
  end subroutine read_config
!-------------------------------------------------------------------------------------|90
end module constants
!-------------------------------------------------------------------------------------|90
! END OF FILE
