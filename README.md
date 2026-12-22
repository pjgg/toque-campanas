# Campañas de SMS con toque.cc, en git

Una plantilla de repositorio para gestionar campañas de SMS de [toque.cc](https://toque.cc) con
GitHub: cada campaña es una carpeta, cada cambio pasa por un pull request y el envío queda
registrado en el historial.

Pulsa **Use this template** para crear tu propio repositorio a partir de este. **Créalo privado**:
va a guardar teléfonos de tus clientes.

## Qué hace

- **Una campaña es una carpeta** dentro de `campanas/` con dos ficheros: `plantilla.txt` (el
  mensaje, con huecos) y `clientes.csv` (una fila por persona).
- **Cada pull request se comprueba solo.** Un workflow valida la plantilla contra el CSV, calcula
  cuántos créditos costaría y enseña cómo quedarían los primeros mensajes. No envía nada ni gasta
  créditos.
- **El envío se lanza a mano**, desde la pestaña Actions. Antes de enviar exige que otra persona
  haya aprobado el pull request de la campaña, la vuelve a comprobar y deja una etiqueta para que
  no salga dos veces.

```
campanas/
├── ejemplo-pedido-listo/      <- un ejemplo; no se puede enviar
│   ├── plantilla.txt
│   └── clientes.csv
└── rebajas-enero/             <- tu campaña
    ├── plantilla.txt
    └── clientes.csv
```

## Antes de empezar

- Una cuenta en [toque.cc](https://toque.cc) con créditos y una API key, que se crea en
  [API Keys](https://toque.cc/dashboard/apikeys).
- toque envía a móviles españoles: 9 dígitos que empiezan por 6 o 7, sin prefijo.
- Sirve cualquier plan de GitHub, también el gratuito.

## Montaje

Se hace una vez. Lo hace quien administra el repositorio.

1. Pulsa **Use this template > Create a new repository** y elige **Private**. Los workflows se
   niegan a funcionar en un repositorio público.
2. En **Settings > Secrets and variables > Actions**, crea el secreto `TOQUE_API_KEY` con tu API
   key de toque.
3. En **Settings > Collaborators**, da permiso de escritura solo a quien pueda enviar campañas.
   Lee [La API key](#la-api-key) antes de añadir a nadie.
4. Comprueba que funciona: copia la carpeta `campanas/ejemplo-pedido-listo` con otro nombre en un
   pull request y mira el resultado de la comprobación.

Opciones, como variables en **Settings > Secrets and variables > Actions > Variables**:

| Variable | Valor | Para qué |
|---|---|---|
| `TOQUE_SIN_VISTA_PREVIA` | `si` | La comprobación no enseña el texto de los mensajes. |
| `TOQUE_EXIGIR_APROBACION` | `no` | Se puede lanzar sin la aprobación de otra persona. Para equipos de una sola persona. |
| `TOQUE_CLI_URL` | una dirección | Descarga el CLI de toque de otra dirección, por ejemplo una versión concreta. |

## Uso diario

Todo se puede hacer desde la web de GitHub, sin instalar nada.

### 1. Crear la campaña

1. En la página del repositorio, pulsa **Add file > Create new file**.
2. Como nombre escribe `campanas/rebajas-enero/plantilla.txt`. Al escribir las barras, GitHub
   crea las carpetas. El nombre de la carpeta solo puede llevar letras sin tilde, números y
   guiones.
3. Escribe el mensaje y pulsa **Commit changes**. Elige **Create a new branch** y abre el pull
   request.
4. Sin salir de esa rama, pulsa **Add file > Upload files** dentro de la carpeta nueva y sube
   `clientes.csv`.

### 2. Mirar la comprobación

En el pull request, abre la pestaña **Checks** y mira el resumen de **Comprobar campañas**. Dice
cuántos mensajes saldrían, cuántos créditos costarían, tu saldo y cómo quedan los primeros
mensajes. Si hay errores, dice en qué fila del CSV están; corrígelos en la misma rama y la
comprobación se repite.

### 3. Pedir la aprobación y mergear

Otra persona revisa el pull request y lo aprueba (**Review changes > Approve**). Después se
mergea. Si se cambia algo tras la aprobación, hay que aprobar otra vez.

### 4. Lanzar

1. Ve a **Actions > Lanzar campaña > Run workflow**.
2. Escribe el nombre de la carpeta (`rebajas-enero`) en los dos campos. El segundo es la
   confirmación.
3. Pulsa **Run workflow**.

El resumen de la ejecución da el identificador de la campaña en toque. El estado de cada mensaje y
el informe de entrega y coste en PDF están en el panel de [toque.cc](https://toque.cc).

## La plantilla y el CSV

`plantilla.txt`:

```text
Hola {{.Nombre}}, tu pedido {{.Pedido}} ya está listo. Te esperamos en {{.Tienda}}.
```

`clientes.csv`:

```csv
phone,Nombre,Pedido,Tienda
600000001,Lucía,A-1042,Gran Vía
600000002,Marcos,A-1043,Ruzafa
```

- La primera fila del CSV son los nombres de las columnas. La columna `phone` es obligatoria.
- Cada hueco `{{.Columna}}` se rellena con la columna de ese nombre. La plantilla ve el nombre con
  mayúscula inicial y sin espacios ni guiones: la columna `fecha_entrega` es `{{.FechaEntrega}}`.
- Se pueden poner condiciones: `{{if .Descuento}}Tienes un {{.Descuento}} de descuento.{{end}}`.
  No se admiten bucles ni variables.
- Límites: la plantilla, 5 KB; el CSV, 200 KB; cada mensaje, 1.600 caracteres.
- Coste: un crédito por SMS. En un SMS caben 160 caracteres, o 70 si el texto lleva «á», «í»,
  «ó», «ú» o un emoji. Un mensaje más largo sale en varias partes y cada una cuesta un crédito.

## Lo que impide

| Situación | Qué pasa |
|---|---|
| El repositorio es público | Ni la comprobación ni el envío funcionan. |
| La campaña tiene errores (un teléfono mal, una columna que falta) | El pull request queda en rojo y el envío se niega. |
| El pull request no lo aprobó otra persona, o se cambió después de aprobarlo | El envío se niega. |
| La campaña ya se lanzó | El envío se niega, salvo que marques **reenviar**. |
| Se lanza desde una rama que no es la principal | El envío se niega. |
| La carpeta empieza por `ejemplo-` | El envío se niega. |

Cada lanzamiento deja una etiqueta `enviada/<campaña>/<fecha>` en el repositorio. La etiqueta se
pone antes de enviar: si el envío fallara a medias, la campaña queda marcada y no vuelve a salir
sin que alguien lo pida.

## Datos personales

- Los CSV llevan teléfonos y nombres de personas. Por eso el repositorio tiene que ser privado y
  con los colaboradores justos.
- Git lo guarda todo: borrar un CSV no lo quita del historial. Si una persona pide que borres sus
  datos, tendrás que reescribir el historial o borrar el repositorio.
- La comprobación enseña los primeros mensajes en el resumen del pull request. Lo ve quien tenga
  acceso al repositorio. Con `TOQUE_SIN_VISTA_PREVIA=si` deja de enseñarlos.
- Si no quieres guardar los datos en git, genera `clientes.csv` en el propio workflow desde tu
  sistema, justo antes de comprobar y de enviar, y guarda en el repositorio solo la plantilla.

## La API key

La API key de toque no tiene permisos parciales: la misma clave que comprueba una campaña puede
enviarla y gastar créditos.

- Cualquiera con permiso de escritura en el repositorio puede lanzar campañas y, cambiando un
  workflow en una rama, leer la clave. Da ese permiso solo a quien confíes el envío.
- No cambies el disparador de los workflows a `pull_request_target`.
- Si la clave se expone, revócala en [API Keys](https://toque.cc/dashboard/apikeys) y crea otra.

## Preguntas frecuentes

**El lanzamiento dice que la campaña ya se lanzó.** Hay una etiqueta `enviada/<campaña>/…` de un
lanzamiento anterior. Si aquel envío falló, mira en el panel de toque.cc si la campaña llegó a
crearse. Si no se creó, lánzala otra vez marcando **reenviar**.

**El lanzamiento dice que falta la aprobación.** El último cambio de la carpeta tiene que haber
entrado por un pull request aprobado por alguien distinto de su autor, y la aprobación tiene que
ser posterior al último cambio. Abre un pull request nuevo con la campaña y pide que lo aprueben.

**Quiero repetir una campaña el mes que viene.** Copia la carpeta con otro nombre
(`rebajas-febrero`) en un pull request nuevo. Así cada envío tiene su carpeta, su revisión y su
etiqueta.

**¿Puedo usarlo desde mi ordenador?** Sí. Con el CLI de toque instalado:
`toque sms check --template campanas/rebajas-enero/plantilla.txt --csv campanas/rebajas-enero/clientes.csv`.

## Licencia

[MIT](LICENSE). Puedes copiar esta plantilla, cambiarla y usarla en tu empresa.
