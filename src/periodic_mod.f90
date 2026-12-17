!> Component periodic 0.2.0: doubly periodic neighbor indices.
!> spec/component/dynamics/shallow_water/periodic/controlled_spec.md
module periodic_mod
  implicit none
  private
  public :: periodic__neighbors

contains

  subroutine periodic__neighbors(nx, ny, ie, iw, jn, js, guard_pass)
    integer, intent(in) :: nx
    integer, intent(in) :: ny
    integer, intent(out) :: ie(nx)
    integer, intent(out) :: iw(nx)
    integer, intent(out) :: jn(ny)
    integer, intent(out) :: js(ny)
    logical, intent(out) :: guard_pass
    integer :: i, j

    guard_pass = (nx >= 3 .and. ny >= 3)
    if (.not. guard_pass) return

    do i = 1, nx
      ie(i) = modulo(i, nx) + 1
      iw(i) = modulo(i + nx - 2, nx) + 1
    end do
    do j = 1, ny
      jn(j) = modulo(j, ny) + 1
      js(j) = modulo(j + ny - 2, ny) + 1
    end do
  end subroutine periodic__neighbors

end module periodic_mod
