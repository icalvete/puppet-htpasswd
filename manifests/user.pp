define htpasswd::user (

  $user       = $name,
  $password   = undef,
  $file       = hiera('htpasswd_file', '/etc/apache2/htpasswd'),
  $ensure     = present,
  $encryption = md5

) {

  if ! $password {
    fail('htpasswd::user needs password parameter.')
  }

  include apache2::utils

  Exec {
    path => '/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin',
  }

  htpasswd::file{$name:
    file => $file
  }

  case $encryption {
    md5:        { $enctype = '-m' }
    sha:        { $enctype = '-s' }
    crypt:      { $enctype = '-d' }
    plain:      { $enctype = '-p' }
    default:    { $enctype = '-m' }
  }

  # Guardas: htpasswd -b reescribe el hash con una sal nueva en cada pasada.
  # Solo se escribe si la contrasena no verifica (htpasswd -v) y solo se borra
  # si el usuario esta en el fichero.
  case $ensure {
    absent:     {
      $cmd    = "htpasswd -b -D $file ${user}"
      $unless = undef
      $onlyif = "grep -q '^${user}:' ${file}"
    }
    default:    {
      $cmd    = "htpasswd -b ${enctype} $file ${user} ${password}"
      $unless = "htpasswd -vb ${file} ${user} ${password}"
      $onlyif = undef
    }
  }

  exec {"manage_user_${name}":
    path    => '/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin',
    command => $cmd,
    unless  => $unless,
    onlyif  => $onlyif,
    require => Htpasswd::File[$name],
  }
}
