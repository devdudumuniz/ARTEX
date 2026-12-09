package agent

import (
	"context"
	"errors"
	"fmt"
)

// AbortCause names why an agent run's context was cancelled. Every cancellation
// site should attach one so the activity trace can report the real initiator.
type AbortCause struct {
	Code  string
	Short string
	Text  string
}

func (c *AbortCause) Error() string { return c.Text }

func cause(code, short, text string) *AbortCause {
	return &AbortCause{Code: code, Short: short, Text: text}
}

// Causef builds a cause that includes runtime-specific detail.
func Causef(code, short, format string, args ...any) *AbortCause {
	return &AbortCause{Code: code, Short: short, Text: fmt.Sprintf(format, args...)}
}

var (
	// Task-level execution context.
	AbortPausedBySchedule = cause("paused_by_schedule", "Janela de agendamento encerrada, tarefa pausada", "A tarefa será retomada na próxima janela de agendamento; esta execução foi interrompida")
	AbortPausedByProxy    = cause("paused_by_proxy", "Proxy global com falha, tarefa pausada", "Falha na conexão do proxy de saída global; a tarefa foi pausada. Será retomada automaticamente quando o proxy for restaurado")
	AbortPausedByUser     = cause("paused_by_user", "Usuário pausou a tarefa",
		"O usuário pausou o task via interface de controle de tarefa (POST /api/tasks/{id}/control, action=pause). Esta rodada de Planner/Worker foi cancelada ativamente -- as intenções em execução retornarão ao frontier (open), e após a recuperação será reexecutado do zero")
	AbortPausedByOrchestrator = cause("paused_by_orchestrator", "Agente de orquestração pausou a tarefa",
		"O planejador chamou a ferramenta pause_task para pausar esta tarefa. Esta rodada de Planner/Worker foi cancelada ativamente -- as intenções em execução retornarão ao frontier (open), e será reexecutado após a recuperação")
	AbortTaskDeleted = cause("task_deleted", "Tarefa excluída",
		"A tarefa está sendo deletada (DELETE /api/tasks/{id}), a barreira de deleção cancelou o Planner, o Worker e o Agent principal em execução -- os resultados desta rodada não serão mais utilizados")
	AbortPausedOnReload = cause("paused_on_reload", "Backend restaurou o estado de pausa da tarefa",
		"No inicialização do backend, o status de pausa da tarefa foi recuperado do estado persistente no banco de dados. Esta rodada foi cancelada -- normalmente, a fase de recuperação não tem Agent em execução")
	AbortGoalMet = cause("goal_met", "Planejador determinou que os objetivos da tarefa foram alcançados",
		"O planejador determinou que os objetivos da tarefa foram atendidos e definiu a tarefa como done, posteriormente cancelando os Workers em execução -- estas intenções serão marcadas como stopped, e não como failed")
	AbortNoResultStop = cause("no_result_stop", "Tempo de espera do encerramento por ausência de resultados esgotado",
		"A tarefa chegou ao checkpoint de sem resultados sem atingir a quantidade e nível de vulnerabilidades esperados, após 90 segundos de margem de finalização, uma cancelamento duro será executado; a intenção será marcada como exausta, e os fatos e ativos já gravados serão preservados")
	AbortSettleDrainTimeout = cause("settle_drain_timeout", "Tempo de espera do encerramento por timeout da tarefa esgotado",
		"A tarefa atingiu o timeout, aguardando o Worker em execução finalizar graciosamente, mas os 90 segundos de margem dreno ainda foram insuficientes, portanto será executado um cancelamento duro; a intenção será marcada como exausta, e os fatos e ativos gravados durante a fase de finalização serão preservados")

	// Per-work context.
	AbortKilledByPlanner = cause("killed_by_planner", "O planejador interrompeu esta intenção",
		"O planejador chamou ativamente kill_work para interromper esta intenção, geralmente indicando que a direção desviou ou não há mais valor em continuar -- a intenção será marcada como stopped, não será reclaimed automaticamente")
	AbortWorkPausedByUser = cause("work_paused_by_user", "O usuário pausou esta intenção de Worker",
		"O usuário pausou a Worker em execução. Este chamado foi cancelado, a intenção foi convertida para paused; todas as intenções registradas, fatos, vulnerabilidades e registros de atividade são preservados, e após a recuperação será reexecutado do zero")
	AbortWorkCancelledByUser = cause("work_cancelled_by_user", "O usuário deletou esta intenção de Worker",
		"O usuário deletou a Worker em execução. Este chamado foi cancelado; após o Worker sair da área de gravação, o servidor processará esta deleção conforme o modo escolhido pelo usuário -- deleção apenas marcará como deletado e preservará todo o output, ou deleção real removerá esta intenção e nos nós downstream que ela suporta")
	AbortWorkFinished = cause("work_finished", "Worker terminou normalmente; o contexto foi liberado",
		"Worker terminou normalmente; o engine libera seu contexto no detachWork. Isso não é uma interrupção da rodada; se aparecer na mensagem de cancelamento, indica que houve race entre o cancelamento e o evento de finalização")
	AbortPausedRaceGuard = cause("paused_race_guard", "Durante a pausa da tarefa, o engine recusa iniciar novo execução",
		"Tarefa está em estado de pausa; o engine recusa emitir novo context de execução para impedir que o Worker seja claimado durante a disputa de pause -- as intenções já claimadas retornam ao frontierr")

	// Main Agent and standalone conversation contexts.
	AbortChatStoppedByUser = cause("chat_stopped_by_user", "O usuário parou esta rodada de conversa",
		"O usuário clicou em parar, cancelando ativamente o rodar do Agent principal ou do Agent de sessão desta rodada. Os registros de atividade gerados são preservados, e pode-se continuar enviando a próxima mensagem")
	AbortChatPausedWithTask = cause("chat_paused_with_task", "Tarefa pausada e a conversa do Agent principal foi cancelada",
		"Quando o usuário pausa a tarefa, a conversa do Agent principal também é sincronamente cancelada. Os registros de atividade gerados são preservados; após a recuperação da tarefa, esta rodada não será replayada automaticamente")
	AbortChatTurnFinished = cause("chat_turn_finished", "Esta rodada de conversa terminou normally e o context foi liberado",
		"Esta rodada de conversa terminou normalmente e o context foi liberado. Isso não é uma interrupção da rodada; se aparecer na mensagem de cancelamento, indica que houve race entre o cancelamento e o evento de finalização")

	// Process-level and per-run hard backstop.
	AbortShutdown = cause("shutdown", "O processo backend está sendo desligado",
		"O processo backend recebeu SIGINT ou SIGTERM, reiniciando, atualizando ou fechando. Todos os Agents em execução serão cancelados; após o restart, as intenções running remanescentes serão resetadas para open e reexecutadas e reexecutamos")
	AbortRunHardTimeout = cause("run_hard_timeout", "O timeout duro da execução única foi acionado",
		"A execução ultrapassou o orçamento soft de parede mais a margem extra, indicando que o modelo fez uma requisição ou uma ferramenta demorou a retornar, impedindo a finalização natural da rodada -- verifique a última chamada de ferramenta que não retornou")
)

// AbortReason resolves the named cause attached to a cancelled run context.
func AbortReason(ctx context.Context) (code, short, text string, ok bool) {
	c := context.Cause(ctx)
	if c == nil {
		return "", "", "", false
	}
	var ac *AbortCause
	if errors.As(c, &ac) {
		return ac.Code, ac.Short, ac.Text, true
	}
	switch {
	case errors.Is(c, context.DeadlineExceeded):
		return "deadline_exceeded", "Contexto upstream atingiu o deadline",
			"Contexto upstream atingiu o deadline，但设置方没有通过 WithTimeoutCause 附加具名原因: " + c.Error(), true
	case errors.Is(c, context.Canceled):
		return "canceled_no_cause", "A parte canceladora não adicionou um motivo nomeado",
			"上游 context 被取消，但取消方没有通过 context.WithCancelCause 附加具名原因；请在 agent/cancelcause.go 登记原因并接入该取消点", true
	default:
		return "other", firstLine(c.Error(), 80), c.Error(), true
	}
}
