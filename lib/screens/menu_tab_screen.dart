import '../widgets/ds/ds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/widgets.dart';

class MenuTabScreen extends StatefulWidget {
  final Function(Product)? onShowProductDetails;

  const MenuTabScreen({super.key, this.onShowProductDetails});

  @override
  State<MenuTabScreen> createState() => _MenuTabScreenState();
}

class _MenuTabScreenState extends State<MenuTabScreen> {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, cartState) {
        return Column(
          children: [
            Expanded(
              child: MenuPicker(
                glass: true,
                onShowProductDetails: widget.onShowProductDetails,
              ),
            ),
            // Набрал — и оформление под рукой, внизу экрана.
            if (cartState.items.isNotEmpty &&
                (context.watch<AuthProvider>().user?.canCreateOrders ?? false))
              _BasketBar(cart: cartState),
          ],
        );
      },
    );
  }
}

/// Полоса под меню, пока в корзине что-то лежит.
///
/// Корзина на кассе — выдвижная панель, и открывалась она одной иконкой в
/// правом верхнем углу. Кассир набирал блюда внизу экрана, а чтобы перейти к
/// адресу, телефону и отправке, должен был вспомнить про угол и дотянуться до
/// него через весь планшет. Полоса говорит, сколько набрано и на сколько, и
/// ведёт туда же одним нажатием.
class _BasketBar extends StatelessWidget {
  const _BasketBar({required this.cart});

  final CartState cart;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final dishes = cart.items.fold(0, (sum, item) => sum + item.quantity);

    return Material(
      color: AppColors.white,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.borderDefault)),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s5,
          AppSpace.s3,
          AppSpace.s5,
          AppSpace.s3,
        ),
        child: Row(
          children: [
            const GlassGlyph.of(
              Icons.shopping_basket_outlined,
              size: 22,
              color: AppColors.grayscale500,
            ),
            const SizedBox(width: AppSpace.s2),
            Text(
              l10n.dishesCount(dishes),
              style: AppStyle.b2Medium.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(width: AppSpace.s3),
            Text(
              // Цифра сервера, когда он ответил: он знает про акции, и это
              // то, что заплатит гость.
              Money.format(cart.quote?.total ?? cart.totalAmount),
              style: AppStyle.h5Semibold.copyWith(color: AppColors.textPrimary),
            ),
            const Spacer(),
            DsButton.primary(
              label: l10n.basketCheckout,
              trailingIcon: Icons.arrow_forward,
              onPressed: () =>
                  context.read<CartBloc>().add(CartUpdateIsExpanded(true)),
            ),
          ],
        ),
      ),
    );
  }
}
