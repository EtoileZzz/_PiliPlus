import 'dart:async';

import 'package:PiliPlus/common/motion/motion_widgets.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/models/dynamics/result.dart';
import 'package:PiliPlus/pages/dynamics/controller.dart';
import 'package:PiliPlus/pages/dynamics/widgets/dynamic_panel.dart';
import 'package:PiliPlus/pages/dynamics_tab/controller.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:PiliPlus/utils/global_data.dart';
import 'package:PiliPlus/utils/waterfall.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class DynamicsTabPage extends StatefulWidget {
  const DynamicsTabPage({super.key, required this.dynamicsType});

  final DynamicsTabType dynamicsType;

  @override
  State<DynamicsTabPage> createState() => _DynamicsTabPageState();
}

class _DynamicsTabPageState extends State<DynamicsTabPage>
    with AutomaticKeepAliveClientMixin, DynMixin {
  final dynamicsController = Get.putOrFind(DynamicsController.new);
  late final DynamicsTabController controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    controller = Get.putOrFind(
      () => DynamicsTabController(dynamicsType: widget.dynamicsType),
      tag: widget.dynamicsType.name,
    );
    super.initState();
  }

  Future<void> onRefresh() {
    dynamicsController.singleRefresh();
    return controller.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return refreshIndicator(
      key: controller.refreshKey,
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        controller: controller.scrollController,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 100),
            sliver: buildPage(
              Obx(() => _buildBody(controller.loadingState.value)),
            ),
          ),
        ],
      ),
    );
  }

  final Set<DynamicItemModel> _dismissingItems = {};

  Widget _buildBody(LoadingState<List<DynamicItemModel>?> loadingState) {
    final stateKey = switch (loadingState) {
      Loading() => const ValueKey('loading'),
      Success(:final response) => ValueKey(identityHashCode(response)),
      Error() => const ValueKey('error'),
    };
    return SliverFluidFadeIn(
      stateKey: stateKey,
      sliver: switch (loadingState) {
        Loading() => dynSkeleton,
        Success(:final response) =>
          response != null && response.isNotEmpty
              ? GlobalData().dynamicsWaterfallFlow
                    ? SliverMasonryGrid(
                        crossAxisSpacing: 4,
                        gridDelegate: dynGridDelegate,
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _itemBuilder(response, index),
                          childCount: response.length,
                        ),
                      )
                    : SliverList.builder(
                        itemBuilder: (context, index) =>
                            _itemBuilder(response, index),
                        itemCount: response.length,
                      )
              : HttpError(onReload: controller.onReload),
        Error(:final errMsg) => HttpError(
          errMsg: errMsg,
          onReload: controller.onReload,
        ),
      },
    );
  }

  Widget _itemBuilder(List<DynamicItemModel> list, int index) {
    if (index == list.length - 1) {
      controller.onLoadMore();
    }
    final item = list[index];
    return FluidStaggerItem(
      index: index,
      generation: identityHashCode(list),
      child: FluidDismissibleWrap(
        key: ObjectKey(item),
        isDismissed: _dismissingItems.contains(item),
        onDismissed: () {
          _dismissingItems.remove(item);
          final data = controller.loadingState.value.data;
          if (data != null && data.remove(item)) {
            controller.loadingState.refresh();
          }
        },
        child: DynamicPanel(
          item: item,
          onRemove: (idStr) async {
            final currentIdx = controller.loadingState.value.data?.indexOf(
              item,
            );
            final removed = await controller.onRemove(
              currentIdx != null && currentIdx >= 0 ? currentIdx : index,
              idStr,
              removeLocally: false,
            );
            if (removed && mounted && _dismissingItems.add(item)) {
              setState(() {});
            }
          },
          onBlock: () {
            if (controller.dynamicsType != .up) {
              if (_dismissingItems.add(item)) {
                setState(() {});
              }
            } else {
              controller.onBlock(index);
            }
          },
          onUnfold: () {
            final currentIdx = controller.loadingState.value.data?.indexOf(
              item,
            );
            controller.onUnfold(
              item,
              currentIdx != null && currentIdx >= 0 ? currentIdx : index,
            );
          },
        ),
      ),
    );
  }
}
