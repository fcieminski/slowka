using System;
using System.Collections.Generic;
using System.Linq;
using Kotobako.Server;
using Kotobako.Settings;

namespace Kotobako.Words;

internal sealed class WaitingSelections(JsonFile<WaitingSelection[]> file)
{
    public IReadOnlyList<WaitingSelection> Items { get; private set; } = file.Load() ?? [];

    public void Add(Selection selection, string? owner) =>
        Save([.. Items, new WaitingSelection(Guid.NewGuid(), selection, WaitingReason.Connection, null, owner)]);

    public void Remove(WaitingSelection removed) => Save([.. Items.Where(item => item.Id != removed.Id)]);

    public void Mark(WaitingSelection marked, WaitingReason reason, string? problem = null) =>
        Save([.. Items.Select(item => item.Id == marked.Id ? item with { Reason = reason, Problem = problem } : item)]);

    public void Claim(string owner) => Save([.. Items.Select(item => item with { Owner = item.Owner ?? owner })]);

    private void Save(WaitingSelection[] items)
    {
        file.Save(items);
        Items = items;
    }
}
