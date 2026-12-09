package agent

import (
	"context"
	"fmt"
	"strings"
	"time"

	"github.com/Autumn-27/norma/harness"
)

// runTrace retains the latest tool call so an interrupted run can identify the
// operation that was still in flight.
type runTrace struct {
	startedAt time.Time
	id        string
	name      string
	input     string
	at        time.Time
	pending   bool
}

func (t *runTrace) start(id, name, input string) {
	t.id, t.name, t.input, t.at, t.pending = id, name, input, time.Now(), true
}

func (t *runTrace) done(id string) {
	if id == t.id {
		t.pending = false
	}
}

var reasonHint = map[harness.TerminalReason]string{
	harness.ReasonCompleted:         "O modelo terminou normalmente esta rodada, mas não deixou resumo de texto; fatos e ativos com base no registro de chamadas de ferramenta desta rodada",
	harness.ReasonMaxTurns:          "Alcance do limite de turnos (MaxTurns): SDK já executou a finalização e gravou fatos e ativos; a intenção será marcada como exausta, para o planejador mudar de direção, não como falha",
	harness.ReasonTimeout:           "O tempo limite de parede da execução única (MaxDuration): no ponto hora, interromper-á a ferramenta em execução e finalizar localmente, gravando os fatos e ativos identificados; a intenção será marcada como exausta",
	harness.ReasonModelError:        "Falha na chamada do modelo ou API (rede, auth, rate limit, erros 5xx do provedor), após esgotar tentativas a intenção será marcada como blocked",
	harness.ReasonBlockingLimit:     "Contexto atingiu limite rígido de tamanho; a solicitação será interceptada antes de ser enviada -- deve-se reduzir a granularidade da intenção ou comprimir o retorno da ferramenta",
	harness.ReasonPromptTooLong:     "Prompt muito longo e contexto de compressão de retry já esgotado -- não é possível continuar a execução",
	harness.ReasonImageError:        "O modelo atual não suporta conteúdo multimodal nesta rodada -- troque por um modelo com suporte visual ou evite que a ferramenta retorne imagens",
	harness.ReasonStopHookPrevented: "Gancho Stop impediu o fim desta rodada, posteriormente não conseguiu continuar -- verifique se as regras do Guard da tarefa estão muito restritivas",
	harness.ReasonHookStopped:       "Ferramenta ou gancho interromperam ativamente a execução -- ex: objetivo fora dos limites ou comando desabilitado -- verifique a explicação do último tool_result",
	harness.ReasonAbortedStreaming: "Interrompido durante a fase de geração de saída de modelo em streaming",
	harness.ReasonAbortedTools:      "Interrompido durante a fase de execução de ferramentas",
}

// terminalText renders a terminal event with no final text into a compact summary
// and a Markdown detail block.
func terminalText(ctx context.Context, term *harness.Terminal, tr *runTrace) (string, string) {
	reason := term.Reason
	aborted := reason == harness.ReasonAbortedStreaming || reason == harness.ReasonAbortedTools
	// Prompt may return ctx.Err directly without a terminal event. Preserve the
	// cancellation cause instead of falling back to an empty/unknown terminal reason.
	if reason == "" && ctx.Err() != nil {
		aborted = true
	}

	var sum string
	if aborted {
		_, short, _, ok := AbortReason(ctx)
		if !ok {
			short = "Não foi possível obter a causa do cancelamento"
		}
		stage := "Em execução"
		switch reason {
		case harness.ReasonAbortedStreaming:
			stage = "Etapa de saída do modelo"
		case harness.ReasonAbortedTools:
			stage = "Etapa de execução de ferramentas"
		}
		sum = "（Execução interrompida: " + short + "; parou em " + stage + progressSuffix(term, tr) + ", não concluído）"
	} else if reason == harness.ReasonMaxTurns || reason == harness.ReasonTimeout {
		sum = "（达到运行预算上限(" + string(reason) + ")，已收尾写回事实" + progressSuffix(term, tr) + "；本次无文字总结）"
	} else {
		hint := terminalReasonHint(reason)
		sum = "（无文字总结，终态 " + terminalReasonLabel(reason) + "：" + firstLine(hint, 80) + "）"
	}

	var b strings.Builder
	b.WriteString(sum)
	b.WriteString("\n\n")
	displayReason := terminalReasonLabel(reason)
	fmt.Fprintf(&b, "- **终态**: `%s` - %s\n", displayReason, terminalReasonHint(reason))
	if aborted {
		code, _, why, ok := AbortReason(ctx)
		if ok {
			fmt.Fprintf(&b, "- **中断原因** (`%s`): %s\n", code, why)
		} else {
			b.WriteString("- **中断原因**: 无法取得；取消方可能没有通过 context.WithCancelCause 附加具名原因\n")
		}
	}
	if term.Err != nil {
		fmt.Fprintf(&b, "- **底层错误**: `%v`\n", term.Err)
	}
	if aborted && strings.TrimSpace(term.Text) != "" {
		b.WriteString("- **取消前已生成的部分输出**:\n\n")
		b.WriteString(term.Text)
		b.WriteString("\n\n")
	}
	if term.Turns > 0 {
		fmt.Fprintf(&b, "- **已执行**: %d 轮模型回合\n", term.Turns)
	}
	if !tr.startedAt.IsZero() {
		fmt.Fprintf(&b, "- **本次运行耗时**: %s\n", roundDur(time.Since(tr.startedAt)))
	}
	if u := term.Usage; u.InputTokens+u.OutputTokens+u.CacheReadTokens+u.CacheWriteTokens > 0 {
		fmt.Fprintf(&b, "- **累计 token**: 输入 %d / 输出 %d / 缓存读 %d / 缓存写 %d\n",
			u.InputTokens, u.OutputTokens, u.CacheReadTokens, u.CacheWriteTokens)
	}
	if tr.name == "" {
		b.WriteString("- **工具调用**: 本次运行还没有发出工具调用就结束了\n")
	} else if tr.pending {
		fmt.Fprintf(&b, "- **中断时正在执行的工具**: `%s`（已运行 %s，**未返回结果**）\n\n  ```json\n  %s\n  ```\n",
			tr.name, roundDur(time.Since(tr.at)), firstLine(tr.input, 300))
	} else {
		fmt.Fprintf(&b, "- **中断前最后一个工具**: `%s`（已正常返回）\n", tr.name)
	}
	return sum, b.String()
}

func terminalReasonLabel(reason harness.TerminalReason) string {
	if reason == "" {
		return "context_canceled"
	}
	return string(reason)
}

func terminalReasonHint(reason harness.TerminalReason) string {
	if hint := reasonHint[reason]; hint != "" {
		return hint
	}
	if reason == "" {
		return "Contexto em execução cancelado, mas nível inferior não gerou evento Terminal"
	}
	return "Terminato desconhecido; o harness pode ter adicionado um novo TerminalReason, por favorcomplete o reasonHint"
}

func progressSuffix(term *harness.Terminal, tr *runTrace) string {
	var parts []string
	if term.Turns > 0 {
		parts = append(parts, fmt.Sprintf("%d rodadas", term.Turns))
	}
	if !tr.startedAt.IsZero() {
		parts = append(parts, roundDur(time.Since(tr.startedAt)))
	}
	if len(parts) == 0 {
		return ""
	}
	return ", executado " + strings.Join(parts, " / ")
}

func roundDur(d time.Duration) string {
	switch {
	case d < time.Minute:
		return d.Round(100 * time.Millisecond).String()
	case d < time.Hour:
		return d.Round(time.Second).String()
	default:
		return d.Round(time.Minute).String()
	}
}
