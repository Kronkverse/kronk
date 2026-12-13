import { fireEvent, render, screen } from '@/testing/rendering';

import { ReachDropdown } from '../reach_dropdown';

const noop = () => undefined;

describe('ReachDropdown', () => {
  it('says the narrowest rung as Me by default', () => {
    render(<ReachDropdown value='self_only' onChange={noop} />);

    expect(screen.getByRole('button').textContent).toContain('Me');
  });

  it('says it another way on a Mate’s profile', () => {
    render(
      <ReachDropdown
        value='self_only'
        onChange={noop}
        selfRung={{
          label: 'Only on Ana’s profile',
          hint: 'Not in anyone’s feed',
        }}
      />,
    );

    expect(screen.getByRole('button').textContent).toContain(
      'Only on Ana’s profile',
    );

    fireEvent.click(screen.getByRole('button'));

    const options = screen.getAllByRole('option');
    expect(options[0]?.textContent).toContain(
      'Only on Ana’s profileNot in anyone’s feed',
    );
    expect(options[1]?.textContent).toContain('Mates');
  });

  // Tal, 2026-12-08: with Krews, five tick boxes; all but Krews unticked
  // is the Krew alone.
  it('ticks tiers on their own, and is Krew only with them all off', () => {
    const onChange = vi.fn();
    const { rerender } = render(
      <ReachDropdown
        value='public'
        onChange={onChange}
        krews={[{ id: '1', name: 'Mayhem' }]}
        selectedKrewIds={['1']}
        onToggleKrew={noop}
      />,
    );

    fireEvent.click(screen.getByRole('button'));
    const option = (name: string) => {
      const found = screen
        .getAllByRole('option')
        .find((o) => o.textContent.includes(name));
      if (!found) throw new Error(`no ${name}`);
      return found;
    };

    // Mates as well as Kronkverse: still everyone.
    fireEvent.click(option('Mates'));
    expect(onChange).not.toHaveBeenCalled();
    expect(option('Mates').getAttribute('aria-selected')).toBe('true');

    fireEvent.click(option('Kronkverse'));
    expect(onChange).toHaveBeenLastCalledWith('mates');
    rerender(
      <ReachDropdown
        value='mates'
        onChange={onChange}
        krews={[{ id: '1', name: 'Mayhem' }]}
        selectedKrewIds={['1']}
        onToggleKrew={noop}
      />,
    );

    fireEvent.click(option('Mates'));
    expect(onChange).toHaveBeenLastCalledWith('self_only');
    rerender(
      <ReachDropdown
        value='self_only'
        onChange={onChange}
        krews={[{ id: '1', name: 'Mayhem' }]}
        selectedKrewIds={['1']}
        onToggleKrew={noop}
      />,
    );

    expect(screen.getAllByRole('button')[0]?.textContent).toContain('Mayhem');
  });
});
