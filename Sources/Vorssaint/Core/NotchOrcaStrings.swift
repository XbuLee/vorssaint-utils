// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

struct NotchOrcaStrings {
    let title: String
    let summary: String
    let runningLabel: String
    let attentionLabel: String
    let activeLabel: String
    let refresh: String
    let openOrca: String
    let loading: String
    let notInstalledTitle: String
    let notInstalledDetail: String
    let disconnectedTitle: String
    let emptyTitle: String
    let emptyDetail: String
    let jumpHint: String
    let workingStatus: String
    let needsYouStatus: String
    let unreadStatus: String
    let doneStatus: String
    let idleStatus: String
}

extension FeatureStrings {
    static func notchOrca(_ language: AppLanguage) -> NotchOrcaStrings {
        switch language {
        case .enUS: return NotchOrcaStrings(
            title: "Orca",
            summary: "Live Orca agents and active workspaces, with one-click jump.",
            runningLabel: "Running",
            attentionLabel: "Attention",
            activeLabel: "Active",
            refresh: "Refresh",
            openOrca: "Open Orca",
            loading: "Checking Orca…",
            notInstalledTitle: "Orca not detected",
            notInstalledDetail: "Install Orca or make sure the orca CLI is available.",
            disconnectedTitle: "Orca unavailable",
            emptyTitle: "No active Orca tasks",
            emptyDetail: "Recent workspaces and agents will appear here.",
            jumpHint: "Open in Orca",
            workingStatus: "Working",
            needsYouStatus: "Needs you",
            unreadStatus: "Unread",
            doneStatus: "Done",
            idleStatus: "Idle"
        )
        case .zhHans: return NotchOrcaStrings(
            title: "Orca",
            summary: "实时监督本机 Orca 活跃任务，并支持一键跳转。",
            runningLabel: "运行中",
            attentionLabel: "待关注",
            activeLabel: "活跃",
            refresh: "刷新",
            openOrca: "打开 Orca",
            loading: "正在连接 Orca…",
            notInstalledTitle: "未检测到 Orca",
            notInstalledDetail: "请安装 Orca 或确认 orca CLI 可用。",
            disconnectedTitle: "无法连接 Orca",
            emptyTitle: "暂无活跃任务",
            emptyDetail: "最近 24 小时的工作区与智能体会显示在这里。",
            jumpHint: "在 Orca 中打开",
            workingStatus: "运行中",
            needsYouStatus: "待确认",
            unreadStatus: "未读",
            doneStatus: "已完成",
            idleStatus: "空闲"
        )
        case .zhTW: return NotchOrcaStrings(
            title: "Orca",
            summary: "即時監控本機 Orca 活躍任務，並支援一鍵跳轉。",
            runningLabel: "執行中",
            attentionLabel: "待關注",
            activeLabel: "活躍",
            refresh: "重新整理",
            openOrca: "開啟 Orca",
            loading: "正在連線 Orca…",
            notInstalledTitle: "未偵測到 Orca",
            notInstalledDetail: "請安裝 Orca 或確認 orca CLI 可用。",
            disconnectedTitle: "無法連線 Orca",
            emptyTitle: "目前沒有活躍任務",
            emptyDetail: "最近 24 小時的工作區與代理程式會顯示在此。",
            jumpHint: "在 Orca 中開啟",
            workingStatus: "執行中",
            needsYouStatus: "待確認",
            unreadStatus: "未讀",
            doneStatus: "已完成",
            idleStatus: "閒置"
        )
        case .zhHK: return NotchOrcaStrings(
            title: "Orca",
            summary: "即時監察本機 Orca 活躍任務，並支援一鍵跳轉。",
            runningLabel: "執行中",
            attentionLabel: "待關注",
            activeLabel: "活躍",
            refresh: "重新整理",
            openOrca: "開啟 Orca",
            loading: "正在連接 Orca…",
            notInstalledTitle: "未偵測到 Orca",
            notInstalledDetail: "請安裝 Orca 或確認 orca CLI 可用。",
            disconnectedTitle: "無法連接 Orca",
            emptyTitle: "暫無活躍任務",
            emptyDetail: "最近 24 小時嘅工作區同智能體會顯示喺呢度。",
            jumpHint: "喺 Orca 中開啟",
            workingStatus: "執行中",
            needsYouStatus: "待確認",
            unreadStatus: "未讀",
            doneStatus: "已完成",
            idleStatus: "閒置"
        )
        case .ptBR: return NotchOrcaStrings(
            title: "Orca",
            summary: "Agentes e workspaces ativos do Orca com acesso rápido.",
            runningLabel: "Em execução",
            attentionLabel: "Atenção",
            activeLabel: "Ativos",
            refresh: "Atualizar",
            openOrca: "Abrir Orca",
            loading: "Verificando Orca…",
            notInstalledTitle: "Orca não detectado",
            notInstalledDetail: "Instale o Orca ou verifique se a CLI orca está disponível.",
            disconnectedTitle: "Orca indisponível",
            emptyTitle: "Nenhuma tarefa ativa do Orca",
            emptyDetail: "Workspaces e agentes recentes aparecerão aqui.",
            jumpHint: "Abrir no Orca",
            workingStatus: "Em execução",
            needsYouStatus: "Requer ação",
            unreadStatus: "Não lido",
            doneStatus: "Concluído",
            idleStatus: "Inativo"
        )
        case .tr: return NotchOrcaStrings(
            title: "Orca",
            summary: "Canlı Orca ajanları ve etkin çalışma alanlarına tek tıkla geçiş.",
            runningLabel: "Çalışıyor",
            attentionLabel: "Dikkat",
            activeLabel: "Etkin",
            refresh: "Yenile",
            openOrca: "Orca’yı Aç",
            loading: "Orca denetleniyor…",
            notInstalledTitle: "Orca algılanmadı",
            notInstalledDetail: "Orca’yı yükleyin veya orca CLI aracının kullanılabilir olduğundan emin olun.",
            disconnectedTitle: "Orca kullanılamıyor",
            emptyTitle: "Etkin Orca görevi yok",
            emptyDetail: "Son çalışma alanları ve ajanlar burada görünür.",
            jumpHint: "Orca’da Aç",
            workingStatus: "Çalışıyor",
            needsYouStatus: "Onay bekliyor",
            unreadStatus: "Okunmamış",
            doneStatus: "Tamamlandı",
            idleStatus: "Boşta"
        )
        case .ru: return NotchOrcaStrings(
            title: "Orca",
            summary: "Активные агенты и рабочие пространства Orca с быстрым переходом.",
            runningLabel: "В работе",
            attentionLabel: "Внимание",
            activeLabel: "Активно",
            refresh: "Обновить",
            openOrca: "Открыть Orca",
            loading: "Проверка Orca…",
            notInstalledTitle: "Orca не найден",
            notInstalledDetail: "Установите Orca или убедитесь, что CLI orca доступен.",
            disconnectedTitle: "Orca недоступен",
            emptyTitle: "Нет активных задач Orca",
            emptyDetail: "Недавние рабочие пространства и агенты появятся здесь.",
            jumpHint: "Открыть в Orca",
            workingStatus: "В работе",
            needsYouStatus: "Ждёт вас",
            unreadStatus: "Не прочитано",
            doneStatus: "Готово",
            idleStatus: "Ожидание"
        )
        case .es: return NotchOrcaStrings(
            title: "Orca",
            summary: "Agentes y espacios de trabajo activos de Orca con salto rápido.",
            runningLabel: "En curso",
            attentionLabel: "Atención",
            activeLabel: "Activos",
            refresh: "Actualizar",
            openOrca: "Abrir Orca",
            loading: "Comprobando Orca…",
            notInstalledTitle: "Orca no detectado",
            notInstalledDetail: "Instala Orca o asegúrate de que la CLI orca esté disponible.",
            disconnectedTitle: "Orca no disponible",
            emptyTitle: "Sin tareas activas de Orca",
            emptyDetail: "Los espacios de trabajo y agentes recientes aparecerán aquí.",
            jumpHint: "Abrir en Orca",
            workingStatus: "En curso",
            needsYouStatus: "Te necesita",
            unreadStatus: "Sin leer",
            doneStatus: "Completado",
            idleStatus: "Inactivo"
        )
        case .sk: return NotchOrcaStrings(
            title: "Orca",
            summary: "Aktívni agenti a pracovné priestory Orca s rýchlym otvorením.",
            runningLabel: "Beží",
            attentionLabel: "Pozornosť",
            activeLabel: "Aktívne",
            refresh: "Obnoviť",
            openOrca: "Otvoriť Orca",
            loading: "Kontrolujem Orca…",
            notInstalledTitle: "Orca sa nenašiel",
            notInstalledDetail: "Nainštalujte Orca alebo overte dostupnosť orca CLI.",
            disconnectedTitle: "Orca nie je dostupný",
            emptyTitle: "Žiadne aktívne úlohy Orca",
            emptyDetail: "Nedávne pracovné priestory a agenti sa zobrazia tu.",
            jumpHint: "Otvoriť v Orca",
            workingStatus: "Beží",
            needsYouStatus: "Čaká na vás",
            unreadStatus: "Neprečítané",
            doneStatus: "Hotovo",
            idleStatus: "Nečinné"
        )
        case .de: return NotchOrcaStrings(
            title: "Orca",
            summary: "Aktive Orca-Agenten und Workspaces mit direktem Sprung.",
            runningLabel: "Läuft",
            attentionLabel: "Hinweis",
            activeLabel: "Aktiv",
            refresh: "Aktualisieren",
            openOrca: "Orca öffnen",
            loading: "Orca wird geprüft…",
            notInstalledTitle: "Orca nicht gefunden",
            notInstalledDetail: "Installiere Orca oder stelle sicher, dass die orca-CLI verfügbar ist.",
            disconnectedTitle: "Orca nicht erreichbar",
            emptyTitle: "Keine aktiven Orca-Aufgaben",
            emptyDetail: "Kürzliche Workspaces und Agenten erscheinen hier.",
            jumpHint: "In Orca öffnen",
            workingStatus: "Läuft",
            needsYouStatus: "Wartet auf dich",
            unreadStatus: "Ungelesen",
            doneStatus: "Fertig",
            idleStatus: "Inaktiv"
        )
        case .fr: return NotchOrcaStrings(
            title: "Orca",
            summary: "Agents et espaces de travail Orca actifs avec accès direct.",
            runningLabel: "En cours",
            attentionLabel: "Attention",
            activeLabel: "Actifs",
            refresh: "Actualiser",
            openOrca: "Ouvrir Orca",
            loading: "Vérification d’Orca…",
            notInstalledTitle: "Orca introuvable",
            notInstalledDetail: "Installez Orca ou vérifiez que la CLI orca est disponible.",
            disconnectedTitle: "Orca indisponible",
            emptyTitle: "Aucune tâche Orca active",
            emptyDetail: "Les espaces de travail et agents récents s’afficheront ici.",
            jumpHint: "Ouvrir dans Orca",
            workingStatus: "En cours",
            needsYouStatus: "Action requise",
            unreadStatus: "Non lu",
            doneStatus: "Terminé",
            idleStatus: "Inactif"
        )
        case .it: return NotchOrcaStrings(
            title: "Orca",
            summary: "Agenti e spazi di lavoro Orca attivi con accesso rapido.",
            runningLabel: "In corso",
            attentionLabel: "Attenzione",
            activeLabel: "Attivi",
            refresh: "Aggiorna",
            openOrca: "Apri Orca",
            loading: "Controllo Orca…",
            notInstalledTitle: "Orca non rilevato",
            notInstalledDetail: "Installa Orca o verifica che la CLI orca sia disponibile.",
            disconnectedTitle: "Orca non disponibile",
            emptyTitle: "Nessuna attività Orca attiva",
            emptyDetail: "Gli spazi di lavoro e gli agenti recenti appariranno qui.",
            jumpHint: "Apri in Orca",
            workingStatus: "In corso",
            needsYouStatus: "Richiede azione",
            unreadStatus: "Non letto",
            doneStatus: "Completato",
            idleStatus: "Inattivo"
        )
        case .ja: return NotchOrcaStrings(
            title: "Orca",
            summary: "稼働中の Orca エージェントとワークスペースを一覧し、ワンクリックで移動します。",
            runningLabel: "実行中",
            attentionLabel: "要確認",
            activeLabel: "稼働",
            refresh: "更新",
            openOrca: "Orca を開く",
            loading: "Orca を確認中…",
            notInstalledTitle: "Orca が見つかりません",
            notInstalledDetail: "Orca をインストールするか、orca CLI が利用可能か確認してください。",
            disconnectedTitle: "Orca に接続できません",
            emptyTitle: "アクティブな Orca タスクはありません",
            emptyDetail: "最近のワークスペースとエージェントがここに表示されます。",
            jumpHint: "Orca で開く",
            workingStatus: "実行中",
            needsYouStatus: "確認待ち",
            unreadStatus: "未読",
            doneStatus: "完了",
            idleStatus: "待機中"
        )
        case .ko: return NotchOrcaStrings(
            title: "Orca",
            summary: "활성 Orca 에이전트와 워크스페이스를 실시간으로 확인하고 바로 이동합니다.",
            runningLabel: "실행 중",
            attentionLabel: "확인 필요",
            activeLabel: "활성",
            refresh: "새로고침",
            openOrca: "Orca 열기",
            loading: "Orca 확인 중…",
            notInstalledTitle: "Orca를 찾을 수 없음",
            notInstalledDetail: "Orca를 설치하거나 orca CLI를 사용할 수 있는지 확인하세요.",
            disconnectedTitle: "Orca에 연결할 수 없음",
            emptyTitle: "활성 Orca 작업 없음",
            emptyDetail: "최근 워크스페이스와 에이전트가 여기에 표시됩니다.",
            jumpHint: "Orca에서 열기",
            workingStatus: "실행 중",
            needsYouStatus: "확인 대기",
            unreadStatus: "읽지 않음",
            doneStatus: "완료",
            idleStatus: "대기"
        )
        case .uk: return NotchOrcaStrings(
            title: "Orca",
            summary: "Активні агенти й робочі простори Orca зі швидким переходом.",
            runningLabel: "У роботі",
            attentionLabel: "Увага",
            activeLabel: "Активні",
            refresh: "Оновити",
            openOrca: "Відкрити Orca",
            loading: "Перевірка Orca…",
            notInstalledTitle: "Orca не знайдено",
            notInstalledDetail: "Установіть Orca або переконайтеся, що CLI orca доступний.",
            disconnectedTitle: "Orca недоступний",
            emptyTitle: "Немає активних завдань Orca",
            emptyDetail: "Нещодавні робочі простори й агенти з’являться тут.",
            jumpHint: "Відкрити в Orca",
            workingStatus: "У роботі",
            needsYouStatus: "Чекає на вас",
            unreadStatus: "Непрочитано",
            doneStatus: "Готово",
            idleStatus: "Очікування"
        )
        }
    }
}
