module mod_netcdf
!-------------------------------------------------------------------------------------|90
!< Module to write/read netcdf data
!< Sowa Shiohama (05/12/2024)
!-------------------------------------------------------------------------------------|90

  use netcdf ! [external]
  use constants, only : &
      version,          &
      mname,            &
      mdate,            &
      case,             &
      caseid,           &
      idate,            &
      cc_threshold
  implicit none
  
  ! list of procedure
  public :: write_netcdf

  private :: handle_err

 !list of valuables and parameters
  character(4), private :: rankchar
  character(8), private :: stepchar

!-------------------------------------------------------------------------------------|90
contains
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
subroutine write_netcdf(&
  filename,   & ![IN]
  x, y,h,     & ![IN]
  u, v, vor )       ![IN]
  !< Modified (2026-12-17): layout of pulse spec §8 (dims time, y, x; arrays (nx,ny,nt)).
  use constants, only : dt
  implicit none

  character(*), intent(in) :: filename
  real(8), intent(in) :: x(:),y(:), h(:,:,:), u(:,:,:), v(:,:,:), vor(:,:,:)

  integer :: XdimID, YdimID, TdimID
  integer :: VDIM3D(3)
  integer :: vx, vy, vt, vh, vu, vv, vs
  integer :: ncid, n, nt
! -----
  nt = size(h, 3)

  call handle_err(nf90_create(trim(filename), nf90_clobber, ncid), __LINE__)

  call handle_err(nf90_put_att(ncid, nf90_global, 'title', 'pulse'), __LINE__)
  call handle_err(nf90_put_att(ncid, nf90_global, 'model', trim(mname)), __LINE__)
  call handle_err(nf90_put_att(ncid, nf90_global, 'version', trim(version)), __LINE__)

  call handle_err(nf90_def_dim(ncid, 'time', nf90_unlimited, TdimID), __LINE__)
  call handle_err(nf90_def_dim(ncid, 'y',    size(y),        YdimID), __LINE__)
  call handle_err(nf90_def_dim(ncid, 'x',    size(x),        XdimID), __LINE__)
  VDIM3D = (/ XdimID, YdimID, TdimID /)

  call handle_err(nf90_def_var(ncid, 'x', nf90_double, XdimID, vx), __LINE__)
  call handle_err(nf90_put_att(ncid, vx, 'units', 'm'), __LINE__)
  call handle_err(nf90_put_att(ncid, vx, 'long_name', 'x coordinate'), __LINE__)
  call handle_err(nf90_def_var(ncid, 'y', nf90_double, YdimID, vy), __LINE__)
  call handle_err(nf90_put_att(ncid, vy, 'units', 'm'), __LINE__)
  call handle_err(nf90_put_att(ncid, vy, 'long_name', 'y coordinate'), __LINE__)
  call handle_err(nf90_def_var(ncid, 'time', nf90_double, TdimID, vt), __LINE__)
  call handle_err(nf90_put_att(ncid, vt, 'units', 's'), __LINE__)
  call handle_err(nf90_put_att(ncid, vt, 'long_name', 'time since start'), __LINE__)
  call handle_err(nf90_def_var(ncid, 'h', nf90_double, VDIM3D, vh), __LINE__)
  call handle_err(nf90_put_att(ncid, vh, 'units', 'm'), __LINE__)
  call handle_err(nf90_put_att(ncid, vh, 'long_name', 'surface displacement'), __LINE__)
  call handle_err(nf90_def_var(ncid, 'u', nf90_double, VDIM3D, vu), __LINE__)
  call handle_err(nf90_put_att(ncid, vu, 'units', 'm s-1'), __LINE__)
  call handle_err(nf90_put_att(ncid, vu, 'long_name', 'eastward velocity'), __LINE__)
  call handle_err(nf90_def_var(ncid, 'v', nf90_double, VDIM3D, vv), __LINE__)
  call handle_err(nf90_put_att(ncid, vv, 'units', 'm s-1'), __LINE__)
  call handle_err(nf90_put_att(ncid, vv, 'long_name', 'northward velocity'), __LINE__)
  call handle_err(nf90_def_var(ncid, 's', nf90_double, VDIM3D, vs), __LINE__)
  call handle_err(nf90_put_att(ncid, vs, 'units', 's-1'), __LINE__)
  call handle_err(nf90_put_att(ncid, vs, 'long_name', 'relative vorticity'), __LINE__)
  call handle_err(nf90_enddef(ncid), __LINE__)

  call handle_err(nf90_put_var(ncid, vx, x), __LINE__)
  call handle_err(nf90_put_var(ncid, vy, y), __LINE__)
  call handle_err(nf90_put_var(ncid, vt, (/ (real(n, 8) * dt, n = 1, nt) /)), __LINE__)
  call handle_err(nf90_put_var(ncid, vh, h,   start=(/1,1,1/)), __LINE__)
  call handle_err(nf90_put_var(ncid, vu, u,   start=(/1,1,1/)), __LINE__)
  call handle_err(nf90_put_var(ncid, vv, v,   start=(/1,1,1/)), __LINE__)
  call handle_err(nf90_put_var(ncid, vs, vor, start=(/1,1,1/)), __LINE__)

  call handle_err(nf90_close(ncid), __LINE__)

  return
end subroutine write_netcdf
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
subroutine handle_err(&
  istat, & ![IN]
  nline)   ![IN]
  implicit none

  integer, intent(in) :: istat
  integer, intent(in) :: nline

  if(istat/= nf90_noerr) then
    write(*,*) 'ERROR : in mod_netcdf_io at ', nline
    write(*,*) nf90_strerror(istat)
    stop
  endif
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
  return
end subroutine handle_err


end module mod_netcdf
!-------------------------------------------------------------------------------------|90
! END OF FILE
