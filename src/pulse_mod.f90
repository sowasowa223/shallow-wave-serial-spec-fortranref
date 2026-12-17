!> Problem pulse 0.3.0: driver of the periodic surface pulse experiment.
!> spec/problem/shallow_water/pulse/controlled_spec.md
!>
!> Profile: centered2_euler (the only profile of §4).
module pulse_mod
  use, intrinsic :: iso_fortran_env, only: real64, error_unit
  use, intrinsic :: iso_c_binding, only: c_int
  use netcdf
  use periodic_mod, only: periodic__neighbors
  use centered2_mod, only: centered2__advect
  use primitive_rhs_mod, only: primitive_rhs__evaluate
  use euler_mod, only: euler__advance
  use vorticity_mod, only: vorticity__diagnose
  implicit none
  private
  public :: pulse_main

  integer, parameter :: dp = real64

  character(len=*), parameter :: problem_id = 'pulse'
  character(len=*), parameter :: problem_version = '0.3.0'

  ! Component IDs and versions (catalog 0.2.0).
  character(len=*), parameter :: rhs_id = 'primitive_rhs', rhs_version = '0.2.0'
  character(len=*), parameter :: boundary_id = 'periodic', boundary_version = '0.2.0'
  character(len=*), parameter :: vorticity_id = 'vorticity', vorticity_version = '0.2.0'
  character(len=*), parameter :: centered2_version = '0.2.0'
  character(len=*), parameter :: euler_version = '0.2.0'

  integer, parameter :: space_centered2 = 1
  integer, parameter :: time_euler = 1

  !> One selectable profile of pulse §4.
  type :: profile_t
    character(len=32) :: id
    character(len=16) :: version
    integer :: space
    integer :: time
    character(len=32) :: space_id
    character(len=16) :: space_version
    character(len=32) :: time_id
    character(len=16) :: time_version
  end type profile_t

  integer, parameter :: nprofiles = 1

  !> Run-time configuration (pulse §5).
  type :: config_t
    character(len=64) :: profile_id
    character(len=16) :: profile_version
    integer :: nx, ny, nsteps
    real(dp) :: dx, dy, dt, depth_ref, gravity, nu, f_cor
    real(dp) :: x_c, y_c, radius, amplitude
    character(len=256) :: output_path
  end type config_t

  !> Open output file handles.
  type :: output_t
    integer :: ncid
    integer :: vid_time, vid_h, vid_u, vid_v, vid_s
  end type output_t

  interface
    subroutine c_exit(status) bind(c, name='exit')
      import :: c_int
      integer(c_int), value :: status
    end subroutine c_exit
  end interface

contains

  !> Entry point: runs the whole experiment; exits nonzero on any error of §9.
  subroutine pulse_main()
    type(config_t) :: cfg
    type(profile_t) :: prof
    type(output_t) :: out
    integer, allocatable :: ie(:), iw(:), jn(:), js(:)
    real(dp), allocatable :: h(:,:), u(:,:), v(:,:), s(:,:)
    logical :: ok
    integer :: n

    call read_configuration(cfg)
    call resolve_profile(cfg, prof)
    call check_parameters(cfg)

    allocate(ie(cfg%nx), iw(cfg%nx), jn(cfg%ny), js(cfg%ny))
    call periodic__neighbors(cfg%nx, cfg%ny, ie, iw, jn, js, ok)
    if (.not. ok) call fail('component_guard_failed', 'periodic__neighbors')

    allocate(h(cfg%nx, cfg%ny), u(cfg%nx, cfg%ny), v(cfg%nx, cfg%ny), s(cfg%nx, cfg%ny))
    call initial_state(cfg, h, u, v)

    call create_output(cfg, prof, out)

    do n = 1, cfg%nsteps
      call step(cfg, prof, ie, iw, jn, js, h, u, v)
      call vorticity__diagnose(cfg%nx, cfg%ny, cfg%dx, cfg%dy, ie, iw, jn, js, u, v, s, ok)
      if (.not. ok) call fail('component_guard_failed', 'vorticity__diagnose')
      call write_record(cfg, out, n, h, u, v, s)
    end do

    call nc_check(nf90_close(out%ncid), 'nf90_close')
  end subroutine pulse_main

  !-------------------------------------------------------------------------
  ! Configuration (§5) and error handling (§9)
  !-------------------------------------------------------------------------

  !> Parse the command line and read the namelist (codes usage, config_not_found, config_read_error).
  subroutine read_configuration(cfg)
    type(config_t), intent(out) :: cfg
    character(len=64) :: profile_id
    character(len=16) :: profile_version
    integer :: nx, ny, nsteps
    real(dp) :: dx, dy, dt, depth_ref, gravity, nu, f_cor, x_c, y_c, radius, amplitude
    character(len=256) :: output_path
    namelist /pulse_config/ profile_id, profile_version, nx, ny, dx, dy, dt, nsteps, &
      depth_ref, gravity, nu, f_cor, x_c, y_c, radius, amplitude, output_path
    integer :: nargs, arglen, unit, ios
    character(len=:), allocatable :: path
    character(len=256) :: iomsg
    logical :: exists

    ! Defaults of §5.
    profile_id = 'centered2_euler'
    profile_version = '0.2.0'
    nx = 42
    ny = 42
    dx = 100000.0_dp
    dy = 100000.0_dp
    dt = 1200.0_dp
    nsteps = 600
    depth_ref = 0.6_dp
    gravity = 9.80665_dp
    nu = 0.0002_dp
    f_cor = 7.29e-5_dp
    x_c = 2000000.0_dp
    y_c = 2000000.0_dp
    radius = 400000.0_dp
    amplitude = 0.1_dp
    output_path = 'OUTPUT.nc'

    nargs = command_argument_count()
    if (nargs > 1) call fail('usage', 'pulse [config_path]')

    if (nargs == 1) then
      call get_command_argument(1, length=arglen)
      allocate(character(len=arglen) :: path)
      call get_command_argument(1, path)
      inquire(file=path, exist=exists)
      if (.not. exists) call fail('config_not_found', path)
      open(newunit=unit, file=path, status='old', action='read', iostat=ios, iomsg=iomsg)
      if (ios /= 0) call fail('config_read_error', path // ': ' // trim(iomsg))
      read(unit, nml=pulse_config, iostat=ios, iomsg=iomsg)
      if (ios /= 0) then
        close(unit)
        call fail('config_read_error', path // ': ' // trim(iomsg))
      end if
      close(unit)
    end if

    cfg%profile_id = profile_id
    cfg%profile_version = profile_version
    cfg%nx = nx
    cfg%ny = ny
    cfg%dx = dx
    cfg%dy = dy
    cfg%dt = dt
    cfg%nsteps = nsteps
    cfg%depth_ref = depth_ref
    cfg%gravity = gravity
    cfg%nu = nu
    cfg%f_cor = f_cor
    cfg%x_c = x_c
    cfg%y_c = y_c
    cfg%radius = radius
    cfg%amplitude = amplitude
    cfg%output_path = output_path
  end subroutine read_configuration

  !> The profiles of §4.
  function profile_table() result(table)
    type(profile_t) :: table(nprofiles)
    table(1) = profile_t('centered2_euler', '0.2.0', space_centered2, time_euler, &
                         'centered2', centered2_version, 'euler', euler_version)
  end function profile_table

  !> Resolve the profile by exact ID and version (codes unknown_profile,
  !> profile_version_mismatch). No substitution.
  subroutine resolve_profile(cfg, prof)
    type(config_t), intent(in) :: cfg
    type(profile_t), intent(out) :: prof
    type(profile_t) :: table(nprofiles)
    integer :: k

    table = profile_table()
    do k = 1, nprofiles
      if (trim(cfg%profile_id) == trim(table(k)%id)) then
        prof = table(k)
        if (trim(cfg%profile_version) /= trim(prof%version)) then
          call fail('profile_version_mismatch', trim(cfg%profile_id) // ' ' // &
                    trim(cfg%profile_version) // ' (expected ' // trim(prof%version) // ')')
        end if
        return
      end if
    end do
    call fail('unknown_profile', trim(cfg%profile_id))
  end subroutine resolve_profile

  !> Constraints of §5 (code invalid_parameter, detail names the variable).
  subroutine check_parameters(cfg)
    type(config_t), intent(in) :: cfg
    if (cfg%nx < 3) call fail('invalid_parameter', 'nx must be >= 3')
    if (cfg%ny < 3) call fail('invalid_parameter', 'ny must be >= 3')
    if (.not. (cfg%dx > 0.0_dp)) call fail('invalid_parameter', 'dx must be > 0')
    if (.not. (cfg%dy > 0.0_dp)) call fail('invalid_parameter', 'dy must be > 0')
    if (.not. (cfg%dt > 0.0_dp)) call fail('invalid_parameter', 'dt must be > 0')
    if (cfg%nsteps < 1) call fail('invalid_parameter', 'nsteps must be >= 1')
    if (.not. (cfg%depth_ref > 0.0_dp)) call fail('invalid_parameter', 'depth_ref must be > 0')
    if (.not. (cfg%gravity > 0.0_dp)) call fail('invalid_parameter', 'gravity must be > 0')
    if (.not. (cfg%nu >= 0.0_dp)) call fail('invalid_parameter', 'nu must be >= 0')
    if (.not. (cfg%radius > 0.0_dp)) call fail('invalid_parameter', 'radius must be > 0')
  end subroutine check_parameters

  !> Write `pulse: error: <code>: <detail>` to standard error and exit with status 1.
  subroutine fail(code, detail)
    character(len=*), intent(in) :: code
    character(len=*), intent(in) :: detail
    write(error_unit, '(a)') 'pulse: error: ' // code // ': ' // detail
    flush(error_unit)
    call c_exit(1_c_int)
  end subroutine fail

  !-------------------------------------------------------------------------
  ! Initial state (§6)
  !-------------------------------------------------------------------------

  subroutine initial_state(cfg, h, u, v)
    type(config_t), intent(in) :: cfg
    real(dp), intent(out) :: h(:,:), u(:,:), v(:,:)
    integer :: i, j
    real(dp) :: x, y

    do j = 1, cfg%ny
      y = real(j - 1, dp) * cfg%dy
      do i = 1, cfg%nx
        x = real(i - 1, dp) * cfg%dx
        h(i, j) = cfg%amplitude * bump(x, cfg%x_c, cfg%radius) * bump(y, cfg%y_c, cfg%radius)
      end do
    end do
    u = 0.0_dp
    v = 0.0_dp
  end subroutine initial_state

  !> B(z; z_c) of §6: cos^2 r for r < 1, else 0, with the non-periodic distance.
  pure function bump(z, z_c, radius) result(b)
    real(dp), intent(in) :: z, z_c, radius
    real(dp) :: b, r
    r = abs(z - z_c) / radius
    if (r < 1.0_dp) then
      b = cos(r)**2
    else
      b = 0.0_dp
    end if
  end function bump

  !-------------------------------------------------------------------------
  ! Step composition (§7)
  !-------------------------------------------------------------------------

  !> Right-hand side of the stage state (h, u, v) with the selected space component.
  subroutine evaluate_rhs(cfg, prof, ie, iw, jn, js, h, u, v, rh, ru, rv)
    type(config_t), intent(in) :: cfg
    type(profile_t), intent(in) :: prof
    integer, intent(in) :: ie(:), iw(:), jn(:), js(:)
    real(dp), intent(in) :: h(:,:), u(:,:), v(:,:)
    real(dp), intent(out) :: rh(:,:), ru(:,:), rv(:,:)
    real(dp), allocatable :: ah(:,:), au(:,:), av(:,:)

    allocate(ah(cfg%nx, cfg%ny), au(cfg%nx, cfg%ny), av(cfg%nx, cfg%ny))
    call advect(cfg, prof, ie, iw, jn, js, u, v, h, ah)
    call advect(cfg, prof, ie, iw, jn, js, u, v, u, au)
    call advect(cfg, prof, ie, iw, jn, js, u, v, v, av)
    call primitive_rhs__evaluate_checked()

  contains

    subroutine primitive_rhs__evaluate_checked()
      logical :: ok
      call primitive_rhs__evaluate(cfg%nx, cfg%ny, cfg%dx, cfg%dy, cfg%depth_ref, cfg%gravity, &
                                   cfg%f_cor, cfg%nu, ie, iw, jn, js, h, u, v, ah, au, av, &
                                   rh, ru, rv, ok)
      if (.not. ok) call fail('component_guard_failed', 'primitive_rhs__evaluate')
    end subroutine primitive_rhs__evaluate_checked

  end subroutine evaluate_rhs

  !> a = A(q) with the space component of the selected profile.
  subroutine advect(cfg, prof, ie, iw, jn, js, u, v, q, a)
    type(config_t), intent(in) :: cfg
    type(profile_t), intent(in) :: prof
    integer, intent(in) :: ie(:), iw(:), jn(:), js(:)
    real(dp), intent(in) :: u(:,:), v(:,:), q(:,:)
    real(dp), intent(out) :: a(:,:)
    logical :: ok

    select case (prof%space)
    case (space_centered2)
      call centered2__advect(cfg%nx, cfg%ny, cfg%dx, cfg%dy, ie, iw, jn, js, u, v, q, a, ok)
      if (.not. ok) call fail('component_guard_failed', 'centered2__advect')
    end select
  end subroutine advect

  !> One step n -> n+1 by the stage protocol of the selected time component.
  subroutine step(cfg, prof, ie, iw, jn, js, h, u, v)
    type(config_t), intent(in) :: cfg
    type(profile_t), intent(in) :: prof
    integer, intent(in) :: ie(:), iw(:), jn(:), js(:)
    real(dp), intent(inout) :: h(:,:), u(:,:), v(:,:)
    real(dp), allocatable :: rh(:,:), ru(:,:), rv(:,:)
    real(dp), allocatable :: h1(:,:), u1(:,:), v1(:,:)
    logical :: ok
    integer :: nx, ny

    nx = cfg%nx
    ny = cfg%ny
    allocate(rh(nx, ny), ru(nx, ny), rv(nx, ny), h1(nx, ny), u1(nx, ny), v1(nx, ny))

    ! R0 = R(Q^n)
    call evaluate_rhs(cfg, prof, ie, iw, jn, js, h, u, v, rh, ru, rv)

    select case (prof%time)
    case (time_euler)
      call euler__advance(nx, ny, cfg%dt, h, u, v, rh, ru, rv, h1, u1, v1, ok)
      if (.not. ok) call fail('component_guard_failed', 'euler__advance')
      h = h1
      u = u1
      v = v1
    end select
  end subroutine step

  !-------------------------------------------------------------------------
  ! Output (§8)
  !-------------------------------------------------------------------------

  subroutine nc_check(status, what)
    integer, intent(in) :: status
    character(len=*), intent(in) :: what
    if (status /= nf90_noerr) call fail('output_error', what // ': ' // trim(nf90_strerror(status)))
  end subroutine nc_check

  subroutine create_output(cfg, prof, out)
    type(config_t), intent(in) :: cfg
    type(profile_t), intent(in) :: prof
    type(output_t), intent(out) :: out
    integer :: ncid, did_t, did_x, did_y, vid_x, vid_y, i, j
    real(dp), allocatable :: xc(:), yc(:)

    call nc_check(nf90_create(trim(cfg%output_path), NF90_CLOBBER, ncid), 'nf90_create')
    out%ncid = ncid

    call nc_check(nf90_def_dim(ncid, 'time', NF90_UNLIMITED, did_t), 'def_dim time')
    call nc_check(nf90_def_dim(ncid, 'y', cfg%ny, did_y), 'def_dim y')
    call nc_check(nf90_def_dim(ncid, 'x', cfg%nx, did_x), 'def_dim x')

    call def_var('x', [did_x], 'm', 'x coordinate', vid_x)
    call def_var('y', [did_y], 'm', 'y coordinate', vid_y)
    call def_var('time', [did_t], 's', 'time since start', out%vid_time)
    call def_var('h', [did_x, did_y, did_t], 'm', 'surface displacement', out%vid_h)
    call def_var('u', [did_x, did_y, did_t], 'm s-1', 'eastward velocity', out%vid_u)
    call def_var('v', [did_x, did_y, did_t], 'm s-1', 'northward velocity', out%vid_v)
    call def_var('s', [did_x, did_y, did_t], 's-1', 'relative vorticity', out%vid_s)

    call put_text('title', 'pulse')
    call put_text('problem_id', problem_id)
    call put_text('problem_version', problem_version)
    call put_text('profile_id', trim(prof%id))
    call put_text('profile_version', trim(prof%version))
    call put_text('rhs_id', rhs_id)
    call put_text('rhs_version', rhs_version)
    call put_text('boundary_id', boundary_id)
    call put_text('boundary_version', boundary_version)
    call put_text('space_id', trim(prof%space_id))
    call put_text('space_version', trim(prof%space_version))
    call put_text('time_id', trim(prof%time_id))
    call put_text('time_version', trim(prof%time_version))
    call put_text('vorticity_id', vorticity_id)
    call put_text('vorticity_version', vorticity_version)
    call put_int('nx', cfg%nx)
    call put_int('ny', cfg%ny)
    call put_int('nsteps', cfg%nsteps)
    call put_real('dx', cfg%dx)
    call put_real('dy', cfg%dy)
    call put_real('dt', cfg%dt)
    call put_real('depth_ref', cfg%depth_ref)
    call put_real('gravity', cfg%gravity)
    call put_real('nu', cfg%nu)
    call put_real('f_cor', cfg%f_cor)
    call put_real('x_c', cfg%x_c)
    call put_real('y_c', cfg%y_c)
    call put_real('radius', cfg%radius)
    call put_real('amplitude', cfg%amplitude)

    call nc_check(nf90_enddef(ncid), 'nf90_enddef')

    allocate(xc(cfg%nx), yc(cfg%ny))
    do i = 1, cfg%nx
      xc(i) = real(i - 1, dp) * cfg%dx
    end do
    do j = 1, cfg%ny
      yc(j) = real(j - 1, dp) * cfg%dy
    end do
    call nc_check(nf90_put_var(ncid, vid_x, xc), 'put_var x')
    call nc_check(nf90_put_var(ncid, vid_y, yc), 'put_var y')
    call nc_check(nf90_sync(ncid), 'nf90_sync')

  contains

    subroutine def_var(name, dimids, units, long_name, varid)
      character(len=*), intent(in) :: name, units, long_name
      integer, intent(in) :: dimids(:)
      integer, intent(out) :: varid
      call nc_check(nf90_def_var(ncid, name, NF90_DOUBLE, dimids, varid), 'def_var ' // name)
      call nc_check(nf90_put_att(ncid, varid, 'units', units), 'put_att units ' // name)
      call nc_check(nf90_put_att(ncid, varid, 'long_name', long_name), 'put_att long_name ' // name)
    end subroutine def_var

    subroutine put_text(name, value)
      character(len=*), intent(in) :: name, value
      call nc_check(nf90_put_att(ncid, NF90_GLOBAL, name, value), 'put_att ' // name)
    end subroutine put_text

    subroutine put_int(name, value)
      character(len=*), intent(in) :: name
      integer, intent(in) :: value
      call nc_check(nf90_put_att(ncid, NF90_GLOBAL, name, value), 'put_att ' // name)
    end subroutine put_int

    subroutine put_real(name, value)
      character(len=*), intent(in) :: name
      real(dp), intent(in) :: value
      call nc_check(nf90_put_att(ncid, NF90_GLOBAL, name, value), 'put_att ' // name)
    end subroutine put_real

  end subroutine create_output

  !> Write record n (time = real(n) * dt) and synchronize the file.
  subroutine write_record(cfg, out, n, h, u, v, s)
    type(config_t), intent(in) :: cfg
    type(output_t), intent(in) :: out
    integer, intent(in) :: n
    real(dp), intent(in) :: h(:,:), u(:,:), v(:,:), s(:,:)
    integer :: start(3), cnt(3)

    start = [1, 1, n]
    cnt = [cfg%nx, cfg%ny, 1]
    call nc_check(nf90_put_var(out%ncid, out%vid_time, [real(n, dp) * cfg%dt], start=[n], count=[1]), &
                  'put_var time')
    call nc_check(nf90_put_var(out%ncid, out%vid_h, h, start=start, count=cnt), 'put_var h')
    call nc_check(nf90_put_var(out%ncid, out%vid_u, u, start=start, count=cnt), 'put_var u')
    call nc_check(nf90_put_var(out%ncid, out%vid_v, v, start=start, count=cnt), 'put_var v')
    call nc_check(nf90_put_var(out%ncid, out%vid_s, s, start=start, count=cnt), 'put_var s')
    call nc_check(nf90_sync(out%ncid), 'nf90_sync')
  end subroutine write_record

end module pulse_mod
