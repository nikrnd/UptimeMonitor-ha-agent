# Vedetta Agent per Home Assistant

Invia le metriche di questa installazione di Home Assistant al server di monitoraggio **Vedetta**.

## Installazione

1. In Vedetta: **Aggiungi server**, dai un nome (es. `home-assistant`) e copia **URL del server** e **token**
   (il token è mostrato una sola volta).
2. Installa questo add-on in uno dei due modi:
   - **Repository**: *Impostazioni → Componenti aggiuntivi → Store dei componenti aggiuntivi → ⋮ → Repository*,
     aggiungi l'URL del repository GitHub di Vedetta, poi installa **Vedetta Agent**.
   - **Add-on locale** (senza GitHub): scarica `http://<server-vedetta>/download/vedetta-ha-addon.zip`,
     estrai la cartella `vedetta_agent` nella cartella `addons` di Home Assistant (con l'add-on *Samba share*
     o *Terminal & SSH*), poi in *Store dei componenti aggiuntivi → ⋮ → Controlla aggiornamenti*: l'add-on
     compare tra i **componenti aggiuntivi locali**.
3. Nella scheda **Configurazione** dell'add-on imposta `server_url` e `token`, poi **Avvia**.
4. Per vedere tutti i processi e i container disattiva la **Modalità protezione** dell'add-on
   (senza, l'add-on vede solo sé stesso: le altre metriche funzionano comunque).

## Opzioni

| Opzione | Descrizione |
|---|---|
| `server_url` | indirizzo del server Vedetta (`https://…` consigliato) |
| `token` | token del server generato da Vedetta |
| `interval` | secondi tra una raccolta e l'altra (default 30) |
| `terminal` | terminale remoto dalla GUI di Vedetta: apre una shell **nel container dell'add-on**, non nel sistema host (default disattivato) |
| `insecure_tls` | accetta certificati non validi (solo test) |
| `updates_check_hours` | ogni quante ore controllare gli aggiornamenti di Home Assistant (default 6, 0 = solo con "Verifica ora") |
| `updates_allowed` | permette di avviare dalla GUI di Vedetta, anche in automatico, gli aggiornamenti di Core, sistema operativo, Supervisor e add-on (default disattivato) |
| `reboot_allowed` | permette di riavviare dalla GUI di Vedetta Home Assistant Core o l'intero host (default disattivato) |

## Cosa viene monitorato

- **Sistema**: CPU, carico, RAM (in uso, cache, libera), swap, disco dati, I/O, traffico di rete, connessioni in ingresso.
- **Processi e container** di Home Assistant (Core, Supervisor, add-on) — richiede la Modalità protezione disattivata.
- **Specifiche**: nome host e versione di Home Assistant OS e Core (letti dal Supervisor), CPU, RAM, dischi.

Non applicabili su Home Assistant OS e quindi disattivati: utenti di sistema, firewall UFW, fail2ban,
aggiornamenti apt.

## Aggiornamenti di Home Assistant

La scheda **Aggiornamenti** del server in Vedetta elenca i componenti con una nuova versione (Core,
sistema operativo, Supervisor, add-on), letti dal Supervisor. Con `updates_allowed` attivo si possono
aggiornare uno alla volta, a scelta o tutti insieme (con backup parziale facoltativo prima di Core e
add-on), e attivare l'**aggiornamento automatico** giornaliero nelle Impostazioni del server. Con
`reboot_allowed` si può riavviare Home Assistant Core o l'host. L'ordine è sempre add-on, Supervisor,
Core e per ultimo il sistema operativo, che riavvia l'host. L'add-on Vedetta Agent non si aggiorna da
Vedetta (il Supervisor lo fermerebbe durante l'operazione): aggiornalo da Home Assistant.

Per questo l'add-on usa il ruolo Supervisor **manager**: senza le due opzioni Vedetta legge soltanto le
versioni.

## Aggiornamenti

A ogni avvio l'add-on scarica l'agent dal server Vedetta (con verifica SHA-256): dopo aver aggiornato
Vedetta basta **riavviare l'add-on** per avere l'agent della stessa versione. Se il server non è
raggiungibile viene usato l'agent scaricato in precedenza.
