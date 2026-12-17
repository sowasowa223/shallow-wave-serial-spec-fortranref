!> Component primitive_rhs 0.2.0: shallow-wave right-hand side in primitive variables.
!> spec/component/dynamics/shallow_water/primitive_rhs/controlled_spec.md
module primitive_rhs_mod
  use, intrinsic :: iso_fortran_env, only: real64
  implicit none
  private
  integer, parameter, public :: dp = real64
  public :: primitive_rhs__evaluate

contains

  subroutine primitive_rhs__evaluate(nx, ny, dx, dy, depth_ref, gravity, f_cor, nu, &
                                     ie, iw, jn, js, h, u, v, ah, au, av, rh, ru, rv, guard_pass)
    integer, intent(in) :: nx
    integer, intent(in) :: ny
    real(dp), intent(in) :: dx
    real(dp), intent(in) :: dy
    real(dp), intent(in) :: depth_ref
    real(dp), intent(in) :: gravity
    real(dp), intent(in) :: f_cor
    real(dp), intent(in) :: nu
    integer, intent(in) :: ie(nx)
    integer, intent(in) :: iw(nx)
    integer, intent(in) :: jn(ny)
    integer, intent(in) :: js(ny)
    real(dp), intent(in) :: h(nx, ny)
    real(dp), intent(in) :: u(nx, ny)
    real(dp), intent(in) :: v(nx, ny)
    real(dp), intent(in) :: ah(nx, ny)
    real(dp), intent(in) :: au(nx, ny)
    real(dp), intent(in) :: av(nx, ny)
    real(dp), intent(out) :: rh(nx, ny)
    real(dp), intent(out) :: ru(nx, ny)
    real(dp), intent(out) :: rv(nx, ny)
    logical, intent(out) :: guard_pass
    integer :: i, j, ip, im, jp, jm
    real(dp) :: dxu, dyv, dxh, dyh, lh, lu, lv

    guard_pass = .false.
    if (nx < 3 .or. ny < 3) return
    if (.not. (dx > 0.0_dp) .or. .not. (dy > 0.0_dp)) return
    if (.not. (depth_ref > 0.0_dp) .or. .not. (gravity > 0.0_dp)) return
    if (.not. (nu >= 0.0_dp)) return
    if (any(ie < 1) .or. any(ie > nx) .or. any(iw < 1) .or. any(iw > nx)) return
    if (any(jn < 1) .or. any(jn > ny) .or. any(js < 1) .or. any(js > ny)) return
    guard_pass = .true.

    do j = 1, ny
      jp = jn(j)
      jm = js(j)
      do i = 1, nx
        ip = ie(i)
        im = iw(i)
        dxu = (u(ip, j) - u(im, j)) / (2.0_dp * dx)
        dyv = (v(i, jp) - v(i, jm)) / (2.0_dp * dy)
        dxh = (h(ip, j) - h(im, j)) / (2.0_dp * dx)
        dyh = (h(i, jp) - h(i, jm)) / (2.0_dp * dy)
        lh = (h(ip, j) - 2.0_dp * h(i, j) + h(im, j)) / dx**2 &
           + (h(i, jp) - 2.0_dp * h(i, j) + h(i, jm)) / dy**2
        lu = (u(ip, j) - 2.0_dp * u(i, j) + u(im, j)) / dx**2 &
           + (u(i, jp) - 2.0_dp * u(i, j) + u(i, jm)) / dy**2
        lv = (v(ip, j) - 2.0_dp * v(i, j) + v(im, j)) / dx**2 &
           + (v(i, jp) - 2.0_dp * v(i, j) + v(i, jm)) / dy**2
        rh(i, j) = ah(i, j) - depth_ref * (dxu + dyv) + nu * lh
        ru(i, j) = au(i, j) - gravity * dxh + f_cor * v(i, j) + nu * lu
        rv(i, j) = av(i, j) - gravity * dyh - f_cor * u(i, j) + nu * lv
      end do
    end do
  end subroutine primitive_rhs__evaluate

end module primitive_rhs_mod
