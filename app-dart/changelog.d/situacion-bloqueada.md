### Correcciones
- **Restricción de portal con la sesión abierta**: si el contribuyente queda restringido mientras usa
  la app, a los pocos minutos la sesión se cierra con el aviso «No puedes usar la app con esta
  cuenta» y «Para más información, comunícate con el SENIAT.». Antes decía «Tu sesión terminó».
- **Ingreso con la situación bloqueada**: con la contraseña correcta, el ingreso muestra ese mismo
  aviso arriba del formulario. Antes decía «Usuario o contraseña incorrectos».
- **Ingreso con la llave de acceso y la situación bloqueada**: muestra el mismo aviso y el teléfono
  sigue vinculado. Antes lo trataba como una llave rechazada y volvía al formulario de contraseña.

### Qué probar
1. Iniciar sesión con una cuenta que ya haya entrado antes por la app. Pedir que le cambien la
   situación a «restricción de portal» y seguir usando la app: en menos de 5 minutos, al tocar
   cualquier pantalla con datos, la app vuelve al ingreso con el aviso «No puedes usar la app con
   esta cuenta».
2. Con esa misma cuenta, escribir la contraseña correcta y entrar: sale el mismo aviso arriba del
   formulario, no «Usuario o contraseña incorrectos», y no cuenta como intento fallido.
3. En un teléfono vinculado con esa cuenta, entrar con la llave de acceso: sale el aviso y la tarjeta
   vinculada sigue ahí; «Mi RIF» guardado sigue disponible.
4. Pedir que le devuelvan la situación normal y entrar: todo funciona como antes.

### Problemas conocidos
- Una cuenta que nunca entró por la app (solo existe en el portal) sigue viendo «Usuario o
  contraseña incorrectos» con la situación bloqueada. Es del servidor y no se puede distinguir desde
  la app.
