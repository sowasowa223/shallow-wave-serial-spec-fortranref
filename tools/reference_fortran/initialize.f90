module initialize
!-------------------------------------------------------------------------------------|90
!< Module to initialize fields
!< Sowa Shiohama (12/11/2024)
!< Modified (2026-12-17): center/radius/amplitude from the namelist; amplitude is
!<   applied once (h = A*B(x)*B(y), pulse spec §6) instead of A*B(x) * A*B(y).
!-------------------------------------------------------------------------------------|90
  use constants, only : &
      cor_f,            &
      halo,             &
      xs,               &
      xe,               &
      ys,               &
      ye,               &
      x_c,              &
      y_c,              &
      radius,           &
      amplitude
  implicit none
contains
!-------------------------------------------------------------------------------------|90
  subroutine initialize_field(x,y,u0,u1,v0,v1, h0, h1,ni,nj)
    real(8), intent(in) :: x(:), y(:)
    real(8), intent(inout) :: u0(:,:),u1(:,:),v0(:,:),v1(:,:), h0(:,:), h1(:,:)
    integer , intent(in) :: ni,nj

    real(8) :: workx, worky,initx,inity
    integer :: i, j

    write(*,*)"grid info: "
    write(*,*)"halo: ", halo
    write(*,*)"ni, xs, xe: ", ni, xs, xe
    write(*,*)"nj, ys, ye: ", nj, ys, ye
    write(*,*)"coriolis factor: ", cor_f

    !< initialize data
    u0 = 0.0d0
    u1 = 0.0d0
    v0 = 0.0d0
    v1 = 0.0d0
    h0 = 0.0d0
    h1 = 0.0d0

    !set initial condition
    do j = ys,ye
      worky = abs(y(j)- y_c)
      if (worky < radius) then
        inity = cos(worky/radius)**2
      else
        inity = 0.d0
      end if
      do i = xs, xe
        workx = abs(x(i) - x_c)
        if(workx < radius) then
          initx = cos(workx/radius)**2
        else
          initx = 0.d0
        endif
          h0(j,i) = amplitude * (initx * inity)
      enddo
    enddo

  end subroutine initialize_field
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
end module initialize
!-------------------------------------------------------------------------------------|90
! END OF FILE
