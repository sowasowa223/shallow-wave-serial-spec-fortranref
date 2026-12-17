program main
!-------------------------------------------------------------------------------------|90
!< Main program for 2D shallow wave simulations
!< Sowa Shiohama(12/11/2024)
!< Modified (2026-12-17) to the settings of the pulse spec (centered2_euler):
!<   - parameters read from the namelist &pulse_config (constants::read_config)
!<   - physical cell i (xs..xe) is at x = (i-xs)*dx, so the first physical cell is at 0
!<   - the periodic boundary is applied to the initial state before the first step
!<   - only the physical cells are written, in the layout of pulse spec §8
!-------------------------------------------------------------------------------------|90
  use constants, only : &
      pi,               &
      nu,               &
      grav,             &
      tstep,            &
      dt,               &
      dx,               &
      dy,               &
      ni,               &
      nj,               &
      base_hgt,         &
      cor_f,            &
      adv_backward,     &
      do_coriolis,      &
      do_diffusion,     &
      halo,             &
      xs,               &
      xe,               &
      ys,               &
      ye,               &
      nx,               &
      ny,               &
      output_path,      &
      read_config
  use initialize
  use calculation
  use mod_netcdf
  implicit none

  integer i, j,time, time1
 !character(128) :: fname_input = 'INPUT.nc'
  character(256) :: fname_output

  real(8), allocatable :: x(:), y(:)
  real(8), allocatable :: u0(:,:),u1(:,:),v0(:,:),v1(:,:), h0(:,:), h1(:,:), vor(:,:)
  real(8), allocatable :: nc_h(:,:,:),nc_u(:,:,:),nc_v(:,:,:), nc_vor(:,:,:)
  real(8) :: adv_term, dif_term, pgf_term, cnv_term, cor_term
  real(8) :: cfl


!-------------------------------------------------------------------------------------|90
! START MAIN ROUTINE
!-------------------------------------------------------------------------------------|90
  
  write (*,*) "###------------------------------------------"
  write (*,*) "### 2DIMENTION SHALLOW WAVE SIMULATION       "
  write (*,*) "###------------------------------------------"

  call read_config()
  fname_output = output_path

  !< allocate variables
  allocate( x(ni),y(nj))
  call setgrids(x,y)  !<define grids
  allocate( u0(nj,ni), u1(nj,ni), v0(nj,ni), v1(nj,ni), h0(nj,ni), h1(nj,ni), vor(nj, ni) )
  allocate( nc_h(nx,ny,tstep), nc_u(nx,ny,tstep), nc_v(nx,ny,tstep), nc_vor(nx,ny,tstep) )

  !< initialize variables
  call initialize_field(x,y,u0,u1,v0,v1, h0, h1,ni,nj) 
  call periodic_boundary_condition(u0, v0, h0)
  call dump_values('initial')
  cfl = 0


  !< calculate  
  do time = 1,tstep
    !< tendency calculation
    do j = ys,ye
      do i = xs, xe

        !< tendency u
          !-------------------------------------------------------------------------------------|90
        call advection(i,j,u0,v0,u0,adv_term)
        call coriolis(i, j, v0, +1,cor_term)
        pgf_term = - grav*(h0(j,i+1)- h0(j,i-1))/(2.d0*dx)
        call diffusion(i,j,u0,dif_term)

        !< update u
        u1(j,i) = u0(j,i) + (pgf_term + cor_term + dif_term + adv_term) * dt 

        !< tendency v
          !-------------------------------------------------------------------------------------|90
        call advection(i,j,u0,v0,v0,adv_term)
        call coriolis(i, j, u0, -1,cor_term)
        pgf_term = - grav*(h0(j+1,i)- h0(j-1,i))/(2.d0*dy)
        call diffusion(i,j,v0,dif_term)
          
        !< update v
        v1(j,i) = v0(j,i) + (pgf_term + cor_term + dif_term + adv_term) * dt 

        !< tendency h
          !-------------------------------------------------------------------------------------|90
        call advection(i,j, u0,v0,h0,adv_term)
        call cnv(i,j,u0,v0,cnv_term)
        call diffusion(i,j,h0,dif_term)

        !< update h
        h1(j,i) = h0(j,i) + (cnv_term + adv_term + dif_term) * dt
      enddo
    enddo
   
    !< calculate cfl-condition
    cfl = (max(maxval(abs(u1)), maxval(abs(v1))) * dt) / min(dx, dy)


    !< periodic boundary condition
    call periodic_boundary_condition(u1, v1, h1)

    !< up to date (switch the arrays)
    u0(:,:) = u1(:,:)
    v0(:,:) = v1(:,:)
    h0(:,:) = h1(:,:)



    !< calculate vorticity
    call vorticity(u1, v1)

    !< save data for nc_array
    nc_h(:,:,time)   = transpose(h1(ys:ye,xs:xe))
    nc_v(:,:,time)   = transpose(v1(ys:ye,xs:xe))
    nc_u(:,:,time)   = transpose(u1(ys:ye,xs:xe))
    nc_vor(:,:,time) = transpose(vor(ys:ye,xs:xe))
    
  enddo

  call dump_values('fields')

  !< save data in NETCDF file
  call write_netcdf( fname_output, & ! [IN]
                     x(xs:xe), y(ys:ye), & ! [IN]
                     nc_h,         & ! [IN]
                     nc_u, nc_v, nc_vor)! [IN]

   !call write_netcdf( fname_output, &
                     !fname_input,  &
                     !x, y, nc_h, nc_u,nc_v)


  !< deallocate variables
  deallocate( x, y )
  deallocate( u0, u1, v0, v1, h0, h1 )
  deallocate( nc_h, nc_u, nc_v )

  write (*,*) "---------------------------"
  write (*,*) "### COMPLETE"

!-------------------------------------------------------------------------------------|90
! END MAIN ROUTINE
!-------------------------------------------------------------------------------------|90


contains
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
  subroutine setgrids(x,y)
    real(8), intent(inout) :: x(:),y(:)
    integer :: i
! -----
    
    do i= 1,ni
      x(i) = real(i-xs, 8) * dx
    enddo

    do i= 1,nj
      y(i) = real(i-ys, 8) * dy
    enddo

    return
  endsubroutine setgrids

  !integer, intent(in) :: nj
   ! real(8), intent(in) :: dy
    !integer :: i
    
    !allocate(y(nj))
    !y(1) = 0.d0
    !do i= 2,nj
     ! y(i) = y(i-1) + dy
    !enddo
  !endsubroutine setgrids_y
!-------------------------------------------------------------------------------------|90



!-------------------------------------------------------------------------------------|90
  !< For make_golden.py only: if PULSE_REF_DUMP names a directory, write the values there as
  !< raw float64 (stream access, native byte order):
  !<   initial.bin : h at t = 0 on the physical cells, shape (nx, ny), i fastest
  !<   fields.bin  : h, u, v, s of every record, each of shape (nx, ny, tstep)
  subroutine dump_values(which)
    character(*), intent(in) :: which
    character(512) :: path
    integer :: plen, stat, unit
! -----
    call get_environment_variable('PULSE_REF_DUMP', path, plen, stat)
    if (stat /= 0 .or. plen == 0) return
    if (which == 'initial') then
      open(newunit=unit, file=path(1:plen)//'/initial.bin', access='stream', form='unformatted', &
           status='replace', action='write')
      write(unit) transpose(h0(ys:ye, xs:xe))
    else
      open(newunit=unit, file=path(1:plen)//'/fields.bin', access='stream', form='unformatted', &
           status='replace', action='write')
      write(unit) nc_h, nc_u, nc_v, nc_vor
    endif
    close(unit)
  end subroutine dump_values
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90  
  subroutine vorticity(u, v)
    real(8), intent(in) :: u(:,:), v(:,:)
    integer :: i, j
! -----

    vor = 0.d0
    do j = ys, ye
      do i = xs, xe
        vor(j,i) =  (v(j,i+1) - v(j,i-1) ) / (dx*2.e0) - (u(j+1,i) - u(j-1,i) ) / (dy*2.e0)
      enddo
    enddo
      
    return
  end subroutine vorticity
!-------------------------------------------------------------------------------------|90

!-------------------------------------------------------------------------------------|90
  subroutine periodic_boundary_condition(u1, v1, h1)
    real(8), intent(inout) :: u1(:,:), v1(:,:), h1(:,:)
! -----

    u1(ys-1,:)  = u1(ye,:) ! right -> left
    u1(ye+1,:) = u1(ys,:)   ! left  -> right
    v1(ys-1,:)  = v1(ye,:) ! right -> left
    v1(ye+1,:) = v1(ys,:)   
    h1(ys-1,:) = h1(ye,:) ! right -> left
    h1(ye+1,:)   = h1(ys,:)

    u1(:,xs-1)  = u1(:,xe) ! right -> left
    u1(:,xe+1) = u1(:,xs)   ! left  -> right
    v1(:,xs-1)  = v1(:,xe) ! right -> left
    v1(:,xe+1) = v1(:,xs)   ! left  -> right
    h1(:,xs-1)  = h1(:,xe) ! right -> left
    h1(:,xe+1) = h1(:,xs)   ! left  -> right

    return
  end subroutine periodic_boundary_condition
endprogram main
!-------------------------------------------------------------------------------------|90
! END OF FILE
