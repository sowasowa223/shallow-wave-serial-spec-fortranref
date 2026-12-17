module calculation
!-------------------------------------------------------------------------------------|90
!< Module to define calsulation scheme
!< Sowa Shiohama(12/11/2024)
!< Modified (2026-12-17): run-time array sizes; y-advection divides by 2*dy (was 2*dx).
!-------------------------------------------------------------------------------------|90
  use constants, only :   &
             nu,          &
             dx,          &
             dy,          &
             cor_f,       &
             base_hgt,    &
             adv_backward,&
             do_diffusion,&
             do_coriolis

  implicit none

contains
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
  subroutine advection(i,j,u,v,var,adv_term)
    integer, intent(in) :: i, j
    real(8), intent(in) :: u(:,:)
    real(8), intent(in) :: var(:,:)
    real(8), intent(in) :: v(:,:)
    real(8), intent(inout) :: adv_term
! -----
    if (adv_backward) then
      adv_term = -u(j,i) * (var(j,i) - var(j,i-1))/ (2.d0*dx) + -v(j,i) * (var(j,i)- var(j-1,i))/ (2.d0*dy)
    else
      adv_term = -u(j,i) * (var(j,i+1) - var(j,i-1))/ (2.d0*dx) + -v(j,i) * (var(j+1,i)- var(j-1,i))/ (2.d0*dy)
    endif

    return
  end subroutine advection
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
  subroutine diffusion(i, j, var,dif_term)
    integer, intent(in) :: i,j
    real(8), intent(in) :: var(:,:)
    real(8), intent(inout) :: dif_term
! -----
    if (do_diffusion) then
      dif_term = nu * ((var(j,i+1) - 2.d0*var(j,i) + var(j,i-1))/(dx*dx)  &
                     + (var(j+1,i) - 2.d0*var(j,i) + var(j-1,i))/(dy*dy))
    else
      dif_term = 0.d0
    endif

    return
  end subroutine diffusion
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
  subroutine coriolis(i, j, vel, sign, cor_term)
    integer, intent(in) :: i, j
    real(8), intent(in) :: vel(:,:)
    integer, intent(in) :: sign
    real(8), intent(inout) :: cor_term
! -----
    if ( do_coriolis ) then
      cor_term = sign * cor_f * vel(j,i)
    else
      cor_term = 0.d0
    endif

    return
  end subroutine coriolis
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
  subroutine cnv(i, j, u, v,cnv_term)
    integer, intent(in) :: i,j
    real(8), intent(in) :: u(:,:),v(:,:)
    real(8), intent(inout) :: cnv_term
! -----

    cnv_term = - base_hgt * ((u(j,i+1) - u(j,i-1)) /(2.d0*dx) + (v(j+1,i) - v(j-1,i))/(2.d0*dy))

    return
  end subroutine cnv
!-------------------------------------------------------------------------------------|90

end module calculation
!-------------------------------------------------------------------------------------|90
! END OF FILE
