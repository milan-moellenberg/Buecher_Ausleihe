<template>
  <div class="admin-container" :class="{ 'is-expanded': isLoggedIn }">
    <!-- 1. PASSWORT-ABFRAGE -->
    <Card v-if="!isLoggedIn" class="login-card">
      <template #title>🔒 Admin Login</template>
      <template #content>
        <div class="dialog-form">
          <div class="field">
            <label>Admin-Passwort eingeben:</label>
            <InputPassword 
              v-model="adminPasswordInput" 
              :feedback="false" 
              toggleMask 
              placeholder="Passwort" 
              class="full-width" 
              @keyup.enter="login"
            />
          </div>
          <Button label="Anmelden" icon="pi pi-lock-open" severity="primary" class="full-width" @click="login" />
        </div>
      </template>
    </Card>

    <!-- 2. HAUPT-DASHBOARD -->
    <div v-else class="dashboard-content">
      <div class="dashboard-header no-print">
        <h2>🛠️ Admin Dashboard</h2>
        <Button label="Abmelden" icon="pi pi-sign-out" severity="secondary" text @click="logout" />
      </div>

      <!-- PrimeVue v4 Tabs -->
      <Tabs value="0" class="no-print">
        <TabList>
          <Tab value="0">📦 Kisten</Tab>
          <Tab value="1">👥 Lehrkräfte / User</Tab>
          <Tab value="2">📋 Alle Ausleihen</Tab>
        </TabList>

        <TabPanels>
          <!-- REITER 1: KISTEN -->
          <TabPanel value="0">
            <div class="action-bar">
              <!-- Drucken regeneriert nun automatisch im Hintergrund -->
              <Button 
                v-if="selectedKisten.length > 0"
                :label="`QR-Codes drucken (${selectedKisten.length})`" 
                icon="pi pi-print" 
                severity="info" 
                :loading="isPrintingLoading"
                @click="handlePrintAction" 
              />
              <Button 
                label="Neue Kiste anlegen" 
                icon="pi pi-plus" 
                severity="success" 
                @click="showNewKisteDialog = true" 
              />
            </div>

            <DataTable 
              :value="kistenWithStatus" 
              v-model:selection="selectedKisten"
              v-model:expandedRows="expandedRows"
              v-model:filters="kistenFilters"
              filterDisplay="menu"
              :globalFilterFields="['titel', 'kategorie', 'qr_code_id', 'statusText']"
              dataKey="id" 
              responsiveLayout="scroll"
            >
              <Column selectionMode="multiple" headerStyle="width: 3rem"></Column>

              <Column expander style="width: 3rem"></Column>

              <Column field="titel" header="Titel" sortable :showFilterMatchModes="false">
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(kistenWithStatus, 'titel')" 
                    placeholder="Kisten wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="kategorie" header="Kategorie" sortable :showFilterMatchModes="false">
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(kistenWithStatus, 'kategorie')" 
                    placeholder="Kategorien wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="qr_code_id" header="QR-Code" sortable :showFilterMatchModes="false">
                <template #body="slotProps">
                  <div class="qr-cell">
                    <a :href="api.getQrCodeUrl(slotProps.data.id)" target="_blank">
                      <img 
                        :src="api.getQrCodeUrl(slotProps.data.id)" 
                        alt="QR Code" 
                        class="table-qr-img"
                        @error="handleImageError"
                      />
                    </a>
                    <code class="qr-id-subtext">{{ slotProps.data.qr_code_id }}</code>
                  </div>
                </template>
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(kistenWithStatus, 'qr_code_id')" 
                    placeholder="QR-IDs wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="statusText" header="Status" sortable :showFilterMatchModes="false">
                <template #body="slotProps">
                  <Tag 
                    :severity="slotProps.data.statusSeverity" 
                    :value="slotProps.data.statusText" 
                  />
                </template>
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(kistenWithStatus, 'statusText')" 
                    placeholder="Status wählen..." 
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column header="Aktionen" style="width: 5rem">
                <template #body="slotProps">
                  <Button 
                    icon="pi pi-pencil" 
                    severity="info" 
                    size="small" 
                    text 
                    @click="openEditKiste(slotProps.data)" 
                  />
                </template>
              </Column>

              <template #expansion="slotProps">
                <div class="expansion-box">
                  <h4>📜 Ausleihhistorie für "{{ slotProps.data.titel }}"</h4>

                  <p v-if="getKistenHistorie(slotProps.data.id).length === 0" style="color: #888; font-style: italic; margin: 0.5rem 0;">
                    Keine Ausleihen für diese Kiste vorhanden.
                  </p>

                  <DataTable :value="getKistenHistorie(slotProps.data.id)" size="small">
                    <Column header="Ausleiher">
                      <template #body="s">{{ getLehrerName(s.data.ausleih_user_id) }}</template>
                    </Column>
                    <Column header="Ausleihdatum">
                      <template #body="s">{{ formatDatum(s.data.ausleih_datum) }}</template>
                    </Column>
                    <Column header="Status">
                      <template #body="s">
                        <Tag :severity="s.data.status === 'ausgeliehen' ? 'warn' : 'secondary'" :value="s.data.status" />
                      </template>
                    </Column>
                    <Column header="Rückgabedatum">
                      <template #body="s">{{ formatDatum(s.data.rueckgabe_datum) }}</template>
                    </Column>
                    <Column header="Rückgeber">
                      <template #body="s">{{ getLehrerName(s.data.rueckgabe_user_id) }}</template>
                    </Column>
                  </DataTable>
                </div>
              </template>
            </DataTable>

          </TabPanel>

          <!-- REITER 2: USER -->
          <TabPanel value="1">
            <div class="action-bar">
              <Button label="Neuen User anlegen" icon="pi pi-user-plus" severity="success" @click="openNewUser" />
            </div>

            <DataTable 
              :value="users" 
              v-model:filters="usersFilters"
              filterDisplay="menu"
              sortField="short_name"
              :sortOrder="1"
              responsiveLayout="scroll"
            >
              <Column field="id" header="ID" sortable :showFilterMatchModes="false">
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(users, 'id')" 
                    placeholder="IDs wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="short_name" header="Kürzel / Name" sortable :showFilterMatchModes="false">
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(users, 'short_name')" 
                    placeholder="Name wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="rolle" header="Rolle" sortable :showFilterMatchModes="false">
                <template #body="slotProps">
                  <Tag 
                    :severity="slotProps.data.rolle === 'Ehemalig' ? 'secondary' : 'primary'" 
                    :value="slotProps.data.rolle" 
                  />
                </template>
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(users, 'rolle')" 
                    placeholder="Rolle wählen..." 
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column header="Aktionen" style="width: 5rem">
                <template #body="slotProps">
                  <Button 
                    icon="pi pi-pencil" 
                    severity="info" 
                    size="small" 
                    text 
                    @click="openEditUser(slotProps.data)" 
                  />
                </template>
              </Column>
            </DataTable>
          </TabPanel>

          <!-- REITER 3: AUSLEIHHISTORIE -->
          <TabPanel value="2">
            <DataTable 
              :value="ausleihenAngereichert" 
              v-model:filters="ausleihenFilters"
              filterDisplay="menu"
              responsiveLayout="scroll" 
              :paginator="true" 
              :rows="10"
              sortField="ausleih_datum_ts" 
              :sortOrder="-1"
            >
              <Column field="id" header="ID" sortable :showFilterMatchModes="false">
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(ausleihenAngereichert, 'id')" 
                    placeholder="IDs wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="kiste_titel" header="Kiste" sortable :showFilterMatchModes="false">
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(ausleihenAngereichert, 'kiste_titel')" 
                    placeholder="Kisten wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="ausleiher_name" header="Ausleiher" sortable :showFilterMatchModes="false">
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(ausleihenAngereichert, 'ausleiher_name')" 
                    placeholder="Ausleiher wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="ausleih_datum_label" sortField="ausleih_datum_ts" header="Ausleihdatum" sortable :showFilterMatchModes="false">
                <template #body="s">{{ s.data.ausleih_datum_label }}</template>
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(ausleihenAngereichert, 'ausleih_datum_label')" 
                    placeholder="Datum wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="status" header="Status" sortable :showFilterMatchModes="false">
                <template #body="s">
                  <Tag :severity="s.data.status === 'ausgeliehen' ? 'warn' : 'secondary'" :value="s.data.status" />
                </template>
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(ausleihenAngereichert, 'status')" 
                    placeholder="Status wählen..." 
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="rueckgabe_datum_label" sortField="rueckgabe_datum_ts" header="Rückgabedatum" sortable :showFilterMatchModes="false">
                <template #body="s">{{ s.data.rueckgabe_datum_label }}</template>
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(ausleihenAngereichert, 'rueckgabe_datum_label')" 
                    placeholder="Datum wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>

              <Column field="rueckgeber_name" header="Rückgeber" sortable :showFilterMatchModes="false">
                <template #filter="{ filterModel }">
                  <MultiSelect 
                    v-model="filterModel.value" 
                    :options="getFilterOptions(ausleihenAngereichert, 'rueckgeber_name')" 
                    placeholder="Rückgeber wählen..." 
                    filter
                    appendTo="self"
                    class="filter-multiselect"
                  />
                </template>
              </Column>
            </DataTable>
          </TabPanel>
        </TabPanels>
      </Tabs>

      <!-- DRUCK-LAYOUT (NUR PER @media print SICHTBAR) -->
      <div class="print-only-container">
        <div class="print-grid">
          <div v-for="kiste in printKistenList" :key="kiste.id" class="print-card">
            <h3 class="print-title">{{ kiste.titel }}</h3>
            <p v-if="kiste.kategorie" class="print-category">{{ kiste.kategorie }}</p>
            <img :src="api.getQrCodeUrl(kiste.id)" class="print-qr-img" />
            <div class="print-qr-id">{{ kiste.qr_code_id }}</div>
          </div>
        </div>
      </div>
    </div>

    <!-- DIALOGE -->

    <!-- DIALOG: DROPTION DRUCKEN NACH QR-ID ÄNDERUNG -->
    <Dialog v-model:visible="showQrChangedPrintDialog" header="⚠️ QR-Code ID geändert" :modal="true" class="responsive-dialog">
      <div class="dialog-content-box">
        <p>Die QR-Code ID für <strong>"{{ updatedKisteForPrint?.titel }}"</strong> wurde geändert.</p>
        <p class="warning-text">
          Das alte gedruckte Etikett ist nun ungültig. Möchten Sie den neuen QR-Code direkt ausdrucken und erneuern?
        </p>
      </div>
      <template #footer>
        <Button label="Später" severity="secondary" @click="showQrChangedPrintDialog = false" />
        <Button label="Ja, jetzt drucken" icon="pi pi-print" severity="primary" @click="printSingleKiste" />
      </template>
    </Dialog>

    <Dialog v-model:visible="showNewKisteDialog" header="Neue Kiste anlegen" :modal="true" class="responsive-dialog">
      <div class="dialog-form">
        <div class="field">
          <label>Titel / Buchtitel</label>
          <InputText v-model="newKiste.titel" maxlength="150" placeholder="z. B. Die Welle (Klassensatz)" />
        </div>
        <div class="field">
          <label>Kategorie</label>
          <InputText v-model="newKiste.kategorie" maxlength="100" placeholder="z. B. Deutsch 8. Klasse" />
        </div>
        <div class="field">
          <label>Beschreibung</label>
          <Textarea v-model="newKiste.beschreibung" maxlength="200" rows="3" placeholder="Optionale Anmerkungen..." />
        </div>
      </div>
      <template #footer>
        <Button label="Abbrechen" severity="secondary" @click="showNewKisteDialog = false" />
        <Button label="Kiste Erstellen" icon="pi pi-check" severity="success" @click="createKiste" />
      </template>
    </Dialog>

    <Dialog v-model:visible="showEditKisteDialog" header="Kiste bearbeiten" :modal="true" class="responsive-dialog">
      <div class="dialog-form">
        <div class="field">
          <label>QR-Code-ID</label>
          <div class="input-with-button">
            <InputText v-model="editKisteData.qr_code_id" maxlength="100" placeholder="QR-Code ID" class="flex-1" />
            <Button 
              icon="pi pi-refresh" 
              severity="secondary" 
              title="Zufällige QR-ID generieren" 
              @click="generateRandomQrId" 
            />
          </div>
          <small class="help-text">⚠️ Bei Änderung wird automatisch ein neues QR-Code-Bild generiert.</small>
        </div>
        <div class="field">
          <label>Titel / Buchtitel</label>
          <InputText v-model="editKisteData.titel" maxlength="150" placeholder="z. B. Die Welle (Klassensatz)" />
        </div>
        <div class="field">
          <label>Kategorie</label>
          <InputText v-model="editKisteData.kategorie" maxlength="100" placeholder="z. B. Deutsch 8. Klasse" />
        </div>
        <div class="field">
          <label>Beschreibung</label>
          <Textarea v-model="editKisteData.beschreibung" maxlength="200" rows="3" placeholder="Optionale Anmerkungen..." />
        </div>
        <div class="field">
          <label>Status</label>
          <Select 
            v-model="editKisteData.statusSelect" 
            :options="[
              { label: 'Aktiv (Verfügbar/Ausleihbar)', value: false },
              { label: 'Inaktiv (Ausgeblendet)', value: true }
            ]" 
            optionLabel="label"
            optionValue="value"
            placeholder="Status wählen" 
            class="full-width"
          />
        </div>
      </div>
      <template #footer>
        <Button label="Abbrechen" severity="secondary" @click="showEditKisteDialog = false" />
        <Button label="Speichern" icon="pi pi-check" severity="success" @click="saveKisteEdit" />
      </template>
    </Dialog>

    <Dialog 
      v-model:visible="showUserDialog" 
      :header="isEditingUser ? 'User bearbeiten' : 'Neuen User anlegen'" 
      :modal="true" 
      class="responsive-dialog"
    >
      <div class="dialog-form">
        <div class="field">
          <label>Kürzel / Name</label>
          <InputText v-model="userFormData.short_name" maxlength="50" placeholder="z. B. MUE (Müller)" />
        </div>
        <div class="field">
          <label>Rolle</label>
          <Select 
            v-model="userFormData.rolle" 
            :options="rollenOptionen" 
            placeholder="Rolle wählen" 
            class="full-width" 
          />
        </div>
      </div>
      <template #footer>
        <Button label="Abbrechen" severity="secondary" @click="showUserDialog = false" />
        <Button label="Speichern" icon="pi pi-check" severity="success" @click="saveUser" />
      </template>
    </Dialog>
  </div>
</template>

<script setup>
import { ref, computed } from 'vue'
import { FilterMatchMode } from '@primevue/core/api'
import api from '../api.js'

import Card from 'primevue/card'
import Button from 'primevue/button'
import InputPassword from 'primevue/password'
import InputText from 'primevue/inputtext'
import Textarea from 'primevue/textarea'
import Select from 'primevue/select'
import MultiSelect from 'primevue/multiselect'
import Tabs from 'primevue/tabs'
import TabList from 'primevue/tablist'
import Tab from 'primevue/tab'
import TabPanels from 'primevue/tabpanels'
import TabPanel from 'primevue/tabpanel'
import DataTable from 'primevue/datatable'
import Column from 'primevue/column'
import Tag from 'primevue/tag'
import Dialog from 'primevue/dialog'

// 1. Auth- & Basis-States
const isLoggedIn = ref(false)
const adminPasswordInput = ref('')
const activeAdminPassword = ref('')

const kisten = ref([])
const users = ref([])
const ausleihen = ref([])
const expandedRows = ref({})
const selectedKisten = ref([])
const printKistenList = ref([])

const rollenOptionen = ref(['Lehrkraft', 'Ehemalig'])

// 2. Dialog-States
const showNewKisteDialog = ref(false)
const newKiste = ref({ qr_code_id: '', titel: '', kategorie: '', beschreibung: '' })

const showEditKisteDialog = ref(false)
const editKisteData = ref({ id: null, qr_code_id: '', original_qr_code_id: '', titel: '', kategorie: '', beschreibung: '' })

const showUserDialog = ref(false)
const isEditingUser = ref(false)
const userFormData = ref({ id: null, short_name: '', rolle: 'Lehrkraft' })

const showQrChangedPrintDialog = ref(false)
const updatedKisteForPrint = ref(null)
const isPrintingLoading = ref(false)

// 3. Filter-States (Mehrfachauswahl pro Spalte)
const kistenFilters = ref({
  titel: { value: null, matchMode: FilterMatchMode.IN },
  kategorie: { value: null, matchMode: FilterMatchMode.IN },
  qr_code_id: { value: null, matchMode: FilterMatchMode.IN },
  statusText: { value: null, matchMode: FilterMatchMode.IN }
})

const ausleihenFilters = ref({
  id: { value: null, matchMode: FilterMatchMode.IN },
  kiste_titel: { value: null, matchMode: FilterMatchMode.IN },
  ausleiher_name: { value: null, matchMode: FilterMatchMode.IN },
  ausleih_datum_label: { value: null, matchMode: FilterMatchMode.IN },
  status: { value: null, matchMode: FilterMatchMode.IN },
  rueckgabe_datum_label: { value: null, matchMode: FilterMatchMode.IN },
  rueckgeber_name: { value: null, matchMode: FilterMatchMode.IN }
})

const usersFilters = ref({
  id: { value: null, matchMode: FilterMatchMode.IN },
  short_name: { value: null, matchMode: FilterMatchMode.IN },
  rolle: { value: null, matchMode: FilterMatchMode.IN }
})

const emit = defineEmits(['data-updated', 'login-changed'])

// 4. Hilfsfunktionen (vor computed-Werten definiert, damit keine Initialisierungsfehler entstehen)
function getLehrerName(userId) {
  if (!userId) return '-'
  const u = users.value.find(x => x.id === userId)
  return u ? u.short_name : `ID #${userId}`
}

function getKistenTitel(kisteId) {
  const k = kisten.value.find(x => x.id === kisteId)
  return k ? k.titel : `Kiste #${kisteId}`
}

function formatDatum(iso) {
  if (!iso) return '-'
  return new Date(iso).toLocaleString('de-DE', { dateStyle: 'medium', timeStyle: 'short' })
}

function getKistenHistorie(kisteId) {
  if (!kisteId || !ausleihen.value) return []
  return ausleihen.value.filter(a => Number(a.kiste_id) === Number(kisteId))
}

function getFilterOptions(list, fieldName) {
  const values = list
    .map(item => item[fieldName])
    .filter(v => v !== undefined && v !== null && v !== '')
  return [...new Set(values)].sort((a, b) =>
    String(a).localeCompare(String(b), 'de', { sensitivity: 'base' })
  )
}

function handleImageError(event) {
  event.target.onerror = null
  event.target.src = 'https://via.placeholder.com/40?text=QR+Error'
}

// 5. Computed-Werte (aufbereitete Listen für Sortierung & Filterung)
const kistenWithStatus = computed(() => {
  const mapped = kisten.value.map(k => {
    const activeLoan = ausleihen.value.find(a => a.kiste_id === k.id && a.status === 'ausgeliehen')

    let statusText = 'Verfügbar'
    let statusSeverity = 'success'
    let statusPriority = 1

    if (k.is_inaktiv) {
      statusText = 'Inaktiv'
      statusSeverity = 'secondary'
      statusPriority = 3
    } else if (activeLoan) {
      statusText = 'Ausgeliehen'
      statusSeverity = 'warn'
      statusPriority = 2
    }

    return {
      ...k,
      kategorie: k.kategorie || 'Keine',
      isAusgeliehen: !!activeLoan,
      statusText,
      statusSeverity,
      statusPriority
    }
  })

  return mapped.sort((a, b) => a.statusPriority - b.statusPriority)
})

const ausleihenAngereichert = computed(() => {
  return ausleihen.value.map(a => ({
    ...a,
    kiste_titel: getKistenTitel(a.kiste_id),
    ausleiher_name: getLehrerName(a.ausleih_user_id),
    ausleih_datum_ts: a.ausleih_datum ? new Date(a.ausleih_datum).getTime() : 0,
    ausleih_datum_label: formatDatum(a.ausleih_datum),
    rueckgabe_datum_ts: a.rueckgabe_datum ? new Date(a.rueckgabe_datum).getTime() : 0,
    rueckgabe_datum_label: formatDatum(a.rueckgabe_datum),
    rueckgeber_name: getLehrerName(a.rueckgabe_user_id)
  }))
})

// 6. Auth & Datenladen
async function login() {
  if (!adminPasswordInput.value) return
  try {
    const res = await api.getHistory(adminPasswordInput.value)
    ausleihen.value = res.data
    activeAdminPassword.value = adminPasswordInput.value
    isLoggedIn.value = true
    adminPasswordInput.value = ''

    emit('login-changed', true)
    await refreshData()
  } catch (err) {
    alert('Falsches Admin-Passwort oder Authentifizierungsfehler!')
  }
}

function logout() {
  isLoggedIn.value = false
  activeAdminPassword.value = ''
  emit('login-changed', false)
}

async function refreshData(keepSelection = false) {
  try {
    const [resK, resU, resA] = await Promise.all([
      api.getKisten(),
      api.getAllUsers(activeAdminPassword.value),
      api.getHistory(activeAdminPassword.value)
    ])

    if (keepSelection) {
      const selectedIds = selectedKisten.value.map(k => k.id)
      kisten.value = resK.data
      selectedKisten.value = kisten.value.filter(k => selectedIds.includes(k.id))
    } else {
      kisten.value = resK.data
      selectedKisten.value = []
    }

    users.value = resU.data
    ausleihen.value = resA.data
  } catch (err) {
    console.error('Fehler beim Aktualisieren der Admin-Daten:', err)
  }
}

// 7. Druck-Logik & QR-ID-Generator
async function handlePrintAction() {
  if (selectedKisten.value.length === 0) return

  isPrintingLoading.value = true
  try {
    const kistenIds = selectedKisten.value.map(k => k.id)
    await api.regenerateQRCodes(activeAdminPassword.value, kistenIds)
    await refreshData(true)

    printKistenList.value = [...selectedKisten.value]

    setTimeout(() => {
      window.print()
    }, 300)
  } catch (err) {
    alert('Fehler beim Vorbereiten des Drucks: ' + (err.response?.data?.detail || err.message))
  } finally {
    isPrintingLoading.value = false
  }
}

function printSingleKiste() {
  showQrChangedPrintDialog.value = false

  if (updatedKisteForPrint.value) {
    printKistenList.value = [updatedKisteForPrint.value]

    setTimeout(() => {
      window.print()
    }, 150)
  }
}

function generateRandomQrId() {
  const randomHex = Math.random().toString(16).substring(2, 10).toUpperCase()
  editKisteData.value.qr_code_id = `KISTE-${randomHex}`
}

// 8. Kisten-Handler
async function createKiste() {
  if (!newKiste.value.titel) {
    alert('Bitte einen Titel angeben!')
    return
  }
  try {
    await api.createKiste(newKiste.value, activeAdminPassword.value)
    alert('Kiste erfolgreich erstellt, QR-Code wurde generiert!')
    showNewKisteDialog.value = false
    newKiste.value = { qr_code_id: '', titel: '', kategorie: '', beschreibung: '' }
    await refreshData()
    emit('data-updated')
  } catch (err) {
    alert('Fehler beim Erstellen der Kiste: ' + (err.response?.data?.detail || err.message))
  }
}

function openEditKiste(kiste) {
  editKisteData.value = { 
    id: kiste.id, 
    qr_code_id: kiste.qr_code_id, 
    original_qr_code_id: kiste.qr_code_id,
    titel: kiste.titel, 
    kategorie: kiste.kategorie || '', 
    beschreibung: kiste.beschreibung || '',
    statusSelect: !!kiste.is_inaktiv
  }
  showEditKisteDialog.value = true
}

async function saveKisteEdit() {
  try {
    const payload = {
      titel: editKisteData.value.titel,
      kategorie: editKisteData.value.kategorie,
      beschreibung: editKisteData.value.beschreibung,
      qr_code_id: editKisteData.value.qr_code_id,
      is_inaktiv: editKisteData.value.statusSelect
    }

    const isQrChanged = editKisteData.value.qr_code_id !== editKisteData.value.original_qr_code_id
    const updated = await api.updateKiste(editKisteData.value.id, payload, activeAdminPassword.value)

    showEditKisteDialog.value = false
    await refreshData()
    emit('data-updated')

    if (isQrChanged) {
      updatedKisteForPrint.value = updated.data
      showQrChangedPrintDialog.value = true
    }
  } catch (err) {
    alert('Fehler beim Aktualisieren der Kiste: ' + (err.response?.data?.detail || err.message))
  }
}

// 9. User-Handler
function openNewUser() {
  isEditingUser.value = false
  userFormData.value = { id: null, short_name: '', rolle: 'Lehrkraft' }
  showUserDialog.value = true
}

function openEditUser(user) {
  isEditingUser.value = true
  userFormData.value = { id: user.id, short_name: user.short_name, rolle: user.rolle || 'Lehrkraft' }
  showUserDialog.value = true
}

async function saveUser() {
  if (!userFormData.value.short_name) {
    alert('Bitte ein Kürzel angeben!')
    return
  }
  try {
    if (isEditingUser.value) {
      await api.updateUser(userFormData.value.id, userFormData.value, activeAdminPassword.value)
      alert('User erfolgreich aktualisiert!')
    } else {
      await api.createLehrer(userFormData.value, activeAdminPassword.value)
      alert('User erfolgreich angelegt!')
    }
    showUserDialog.value = false
    await refreshData()
    emit('data-updated')
  } catch (err) {
    alert('Fehler beim Speichern des Users: ' + (err.response?.data?.detail || err.message))
  }
}
</script>

<style scoped>
.admin-container {
  max-width: 600px;
  width: 100%;
  margin: 0 auto;
  padding: 1rem;
  box-sizing: border-box;
  transition: max-width 0.3s ease;
}

.admin-container.is-expanded {
  max-width: 100% !important;
}

.login-card {
  max-width: 400px;
  margin: 2rem auto;
}

.dashboard-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 1rem;
}

.action-bar {
  margin-bottom: 1rem;
  display: flex;
  justify-content: flex-end;
  gap: 0.5rem;
}

.filter-multiselect {
  min-width: 14rem;
  max-width: 18rem;
}

.qr-cell {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 0.2rem;
}

.table-qr-img {
  width: 45px;
  height: 45px;
  object-fit: contain;
}

.qr-id-subtext {
  font-size: 0.75rem;
  background-color: var(--p-surface-100, #f1f3f5);
  padding: 1px 4px;
  border-radius: 4px;
  color: var(--p-surface-700, #495057);
}

.expansion-box {
  padding: 1rem;
  background-color: #353738; 
  border-radius: 8px;
  border: 1px solid #e9ecef; 
  margin: 0.5rem 0;
}

.expansion-box :deep(.p-datatable) {
  background: transparent;
}

.dialog-form {
  display: flex;
  flex-direction: column;
  gap: 1rem;
  padding-top: 0.5rem;
}

.input-with-button {
  display: flex;
  gap: 0.5rem;
  align-items: center;
}

.dialog-content-box {
  display: flex;
  flex-direction: column;
  gap: 0.8rem;
}

.warning-text {
  color: #c92a2a;
  background-color: #ffe3e3;
  padding: 0.8rem;
  border-radius: 6px;
  border-left: 4px solid #f03e3e;
  font-size: 0.95rem;
  line-height: 1.4;
}

.field {
  display: flex;
  flex-direction: column;
  gap: 0.3rem;
}

.help-text {
  color: var(--p-surface-500, #6c757d);
  font-size: 0.8rem;
}

.full-width {
  width: 100%;
}

.responsive-dialog {
  width: 90vw;
  max-width: 500px;
}

.print-only-container {
  display: none;
}

/* DRUCK-LAYOUT */
@media print {
  .no-print,
  .p-dialog-mask,
  .p-dialog,
  .p-component-overlay,
  :deep(.p-dialog-mask),
  :deep(.p-dialog),
  :deep(.app-header),
  :deep(.p-tablist),
  :deep(.action-bar),
  :deep(.p-datatable),
  :global(.p-dialog-mask),
  :global(.p-dialog),
  :global(.p-component-overlay) {
    display: none !important;
  }

  .admin-container {
    max-width: 100% !important;
    padding: 0 !important;
    margin: 0 !important;
  }

  .print-only-container {
    display: block !important;
  }

  .print-grid {
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    grid-auto-rows: calc(50vh - 20mm);
    gap: 15mm;
    padding: 10mm;
    box-sizing: border-box;
  }

  .print-card {
    border: 2px dashed #333;
    border-radius: 12px;
    padding: 15px;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    text-align: center;
    page-break-inside: avoid;
    break-inside: avoid;
  }

  .print-title {
    font-size: 1.4rem;
    margin: 0 0 5px 0;
    font-weight: bold;
  }

  .print-category {
    font-size: 1rem;
    color: #555;
    margin: 0 0 10px 0;
  }

  .print-qr-img {
    width: 160px;
    height: 160px;
    object-fit: contain;
  }

  .print-qr-id {
    font-family: monospace;
    font-size: 1.2rem;
    font-weight: bold;
    margin-top: 8px;
    background-color: #eee;
    padding: 2px 8px;
    border-radius: 4px;
  }
}
</style>